# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    generate(template::AbstractString, in_dir, out_dir::AbstractString;
             bib=joinpath(@__DIR__, "..", "references.bib"),
             credits=[joinpath(@__DIR__, "..", "rules", "credits.yml")],
             refOut=(domain) -> ReferenceElement(domain),
             filter=(qr) -> true,
             chooser=default_chooser,
             strict=false,
             prefer_higher_degree=true,
             precision=32,
             tol=1e-8,
             extra_fields=Dict())

Read compact quadrature rules from `in_dir`, validate and transform them, select one
representative rule per degree and domain type, and render the selected rules into
output files using `template`.

This is the export-oriented generator used for targets such as the DUNE header files.
Unlike [`generate_rule_overview`](@ref), it does not keep every rule. Instead, after
validation it sorts the rules with `chooser` and keeps only the first rule for each
degree.

Rules with the status `broken` are skipped. Every other rule is checked in three stages. In each of them,
the weights must sum up to the volume of the reference element, and the rule must integrate all
polynomials up to its degree exactly, see [`quadratureAccuracy`](@ref):

1. `expand`: the rule of the file on the canonical reference element, with the limit `1e-8` for the error
   as in the rule files
2. `transform`: a selected rule on the reference element `refOut`, with the same limit
3. `output`: the rounded numbers that are written to the output, with the limit `tol`. The `filter` must
   accept the rounded rule as well.

If a rule fails the second or third stage, the next rule of the same degree is used. A summary of all
failures is printed at the end. The files are only written when all rules are checked, and with `strict`
only if there are no failures. An existing file is replaced by a complete new one.

A rule of degree 0 is not exported and counts as a failure (`degree_zero`): a rule for constants is never
better than one of degree 1 with one point. The templates use the rule of the lowest positive degree for
degree 0.

Each candidate passed to `filter`'s caller and to `chooser` is a `NamedTuple` with the
fields `qr` (the transformed `QuadratureRule`), `reference` (the bib entry of the
source of the coefficients), `original` (vector of bib entries of the first
publications, from `credits`, possibly empty), `note` (a string or `nothing`), `symmetric` (see
[`isFullySymmetric`](@ref)), and `path`.
For backwards compatibility `candidate[1]` is the quadrature rule.

The templates receive per rule:
- `rule["dim"]`, `rule["region"]`, `rule["degree"]`, `rule["quality"]`
- `rule["accuracy"]`: the accuracy of the rounded numbers, see [`quadratureAccuracy`](@ref)
- `rule["coordinates"]`, `rule["weights"]`: the rule on the reference element `refOut`, as strings
- `rule["properties"]`: the properties of the rule, see [`getProperties`](@ref)
- `rule["reference"]`: the formatted source of the coefficients
- `rule["original"]`: vector of formatted original publications. It is empty if
  unknown, or if the original publication is the same as `reference`.
- `rule["note"]`: free-text note, or `nothing`
- `rule["properties"]` also contains `"symmetric"` or `"asymmetric"` on simplices
  and cubes (see [`isFullySymmetric`](@ref))
- `rule["reference_key"]`, `rule["original_keys"]`: the corresponding bibtex keys

Keyword arguments:
- `bib`: BibTeX file used to format references included in the generated output
- `credits`: files with the first publications of the rules, by default `rules/credits.yml`. A credit holds for every file with
  the same points and weights. For other rules, the field `original` of the file is used
- `refOut`: maps a domain type to the reference element used for the exported rule
- `filter`: predicate deciding whether a validated rule is kept as a candidate
- `chooser`: comparison function used to rank competing rules of the same domain
- `strict`: throw an error if any rule fails the verification, and do not write any file
- `tol`: the largest error of the rounded rules, by default `1e-8`. It depends on the number type for which
  the output is used and must be larger than the rounding error, about `10.0^-precision`
- `prefer_higher_degree`: if a rule of higher degree has at most as many points as the
  rule selected for degree `d`, leave degree `d` empty (`missing`). The templates then
  fall through to the higher-degree rule, e.g. the 14-point degree-5 tetrahedron rule is
  also used for degree 4.
- `precision`: number of digits after the decimal point, by default 32. The precision of `BigFloat` must be
  sufficient for them
- `highest_degree`: a dictionary from domains, for example `:triangle`, to the highest degree that is exported. Rules of a higher
  degree are ignored, without any verification
- `extra_fields`: a dictionary with further fields of `rule` in the templates
- `notices`: a dictionary from bibtex keys to the text that must be included with the rules of this source, for example the license.
  The templates receive the lines of the texts for all sources of a file as `notices`

Returns a `NamedTuple` with the fields `broken` (paths of the rules with this status), `failures`
(vector of named tuples `(path, stage, error, reference)`, where `stage` is for example
`:output_polynomials`, `error` the measured error or `nothing`, and `reference` the source of the rule) and `selected` (dictionary domain => vector of selected candidates or `missing`).
"""
function generate(
  template::AbstractString,
  in_dir::Union{AbstractString,AbstractVector{<:AbstractString}},
  out_dir::AbstractString;
  bib = joinpath(@__DIR__,"..","references.bib"),
  credits::AbstractVector{<:AbstractString} = _default_credits(),
  refOut = (domain) -> ReferenceElement(domain),
  filter = (qr)->true,
  chooser = default_chooser,
  strict::Bool = false,
  prefer_higher_degree::Bool = true,
  precision::Integer = 32,
  tol::Real = BROKEN_RULE_ACCURACY,
  highest_degree::AbstractDict{Symbol,<:Integer} = Dict{Symbol,Int}(),
  extra_fields::AbstractDict = Dict(),
  notices::AbstractDict{<:AbstractString,<:AbstractString} = Dict{String,String}()
)
  precision + 1 <= Base.precision(BigFloat) * log10(2) ||
    throw(ArgumentError("BigFloat has $(Base.precision(BigFloat)) bits. This is not enough for $precision digits after the decimal point, use `setprecision`."))

  bibFile = Filesystem.isfile(bib) ? BibParser.parse_file(bib) : Dict()
  credit_table = _credit_table(credits)
  missing_keys = Set{String}()
  function lookup(key::AbstractString)
    haskey(bibFile, key) && return bibFile[key]
    push!(missing_keys, key)
    return BibInternal.Entry(key, Dict("_type" => "misc"))
  end

  Candidate = NamedTuple{(:qr, :reference, :original, :note, :symmetric, :path),
                         Tuple{QuadratureRule, BibInternal.Entry, Vector{BibInternal.Entry}, Union{Nothing,String}, Bool, String}}
  qrs = Dict{Symbol, Vector{Candidate}}()
  for Domain in Base.uniontypes(QuadAtlas.AllDomains)
    qrs[Symbol(Domain)] = Candidate[]
  end

  broken = String[]
  failures = NamedTuple{(:path, :stage, :error, :reference), Tuple{String,Symbol,Union{Nothing,Float64},String}}[]
  function fail(path, reference, stage, error=nothing)
    push!(failures, (; path, stage, error, reference))
    println("  -> error(", _failure_text(last(failures)), ")")
    return false
  end
  function check(qr, path, reference, stage, is_wrong=_is_broken)
    vol = volume(qr.ref)
    error = abs(sum(qr.weights) - vol) / vol
    is_wrong(error) && return fail(path, reference, Symbol(stage, :_weights), error)
    error = quadratureAccuracy(qr)
    is_wrong(error) && return fail(path, reference, Symbol(stage, :_polynomials), error)
    return true
  end
  # Check the numbers as they are written
  function check_output(rule)
    output = _output_rule(rule.qr, precision)
    check(output, rule.path, rule.reference.id, :output, error -> !(error <= tol)) || return false
    return filter(output) || fail(rule.path, rule.reference.id, :output_filter)
  end

  for (root, _, files) in Iterators.flatten(Filesystem.walkdir(dir) for dir in (in_dir isa AbstractString ? [in_dir] : in_dir))
    for file in sort!(collect(f for f in files if endswith(f, ".yml")))
      path = joinpath(root, file)
      println("Parsing '$(path)'")
      record, rule = readRule(BigFloat, path)
      rule.degree <= get(highest_degree, Symbol(rule.domain), typemax(Int)) || continue
      if record.status == "broken"
        push!(broken, path)
        continue
      end
      qr = expand(rule)
      check(qr, path, record.reference, :expand) || continue
      if qr.degree == 0
        fail(path, record.reference, :degree_zero)
        continue
      end
      symmetric = isFullySymmetric(qr) === true
      qr = transform(qr, refOut(domain(qr)))
      if filter(qr)
        original = [lookup(key) for key in _first_publications(RuleEntry(_entry_id(path), record, rule), credit_table)]
        push!(qrs[Symbol(domaintype(qr))], (qr = qr, reference = lookup(record.reference), original = original, note = record.note,
          symmetric = symmetric, path = path))
      end
    end
  end

  maxdegree = Dict{Symbol, Int}()
  for domain in map(Symbol, Base.uniontypes(QuadAtlas.AllDomains))
    maxdegree[domain] = maximum(rule.qr.degree for rule in qrs[domain]; init=0)
  end

  println("Sorting the quadrature rules")
  selected = Dict{Symbol, Vector{Union{Candidate,Missing}}}()
  for domain in map(Symbol, Base.uniontypes(QuadAtlas.AllDomains))
    sort!(qrs[domain]; lt=chooser)
    sel = Vector{Union{Candidate,Missing}}(missing, maxdegree[domain])
    for rule in qrs[domain]
      degree = rule.qr.degree
      if ismissing(sel[degree]) && check(rule.qr, rule.path, rule.reference.id, :transform) && check_output(rule)
        sel[degree] = rule
      end
    end
    prefer_higher_degree && _promote_higher_degree!(sel)
    selected[domain] = sel
  end

  tmpl = Template(
    template;
    config=Dict(
      "autoescape" => false,
      "autospace" => false,
      "lstrip_blocks" => false,
      "trim_blocks" => false,
    ),
  )

  if strict && !isempty(failures)
    _print_generate_summary(broken, failures, missing_keys)
    error("$(length(failures)) quadrature rule(s) failed the verification, no files were written:\n  ",
      join((_failure_text(f) for f in failures), "\n  "))
  end

  println("Generating the output files")
  outputs = Pair{String,String}[]
  bibliography(entry) = entry.id in missing_keys ? entry.id : BibFormatter.format(entry, fmt=:text)
  function convert(rule)
    data = _template_data(rule.qr, precision)
    data["reference"] = bibliography(rule.reference)
    # Only list original publications that differ from the source of the coefficients
    original = [e for e in rule.original if e.id != rule.reference.id]
    data["original"] = String[bibliography(e) for e in original]
    data["original_keys"] = String[e.id for e in original]
    data["reference_key"] = rule.reference.id
    data["note"] = rule.note
    for (key, value) in extra_fields
      get!(data, string(key), value)
    end
    data
  end
  passmissing(f) = rule -> ismissing(rule) ? rule : f(rule)
  for domain in Base.uniontypes(QuadAtlas.AllDomains)
    D = Symbol(domain)
    rules = map(passmissing(convert), selected[D])

    data = Dict(
      :domain => uppercasefirst(string(D)),
      :date => Libc.strftime("%Y-%m-%d", time()),
      :dim => dimension(domain),
      :region => uppercasefirst(region(domain)),
      :maxdegree => maxdegree[D],
      :rules => rules,
      :notices => _notice_lines(notices, rules),
    )

    extension = Filesystem.splitext(template)[end]
    push!(outputs, string(D) * extension => tmpl(init=data))
  end

  # all files are complete, now replace the old ones
  Filesystem.mkpath(out_dir)
  for (name, text) in outputs
    file = joinpath(out_dir, name)
    write(file * ".tmp", text)
    mv(file * ".tmp", file; force=true)
  end

  _print_generate_summary(broken, failures, missing_keys)

  return (broken = broken, failures = failures, selected = selected)
end

# The lines of the notices for the sources of the rules, sorted by source, with an empty line before each notice
function _notice_lines(notices, rules)
  keys = sort!(unique(rule["reference_key"] for rule in skipmissing(rules)))
  return String[line for key in keys if haskey(notices, key) for line in ["", split(chomp(notices[key]), '\n')...]]
end

# Replace the rule selected for degree `d` by nothing (`missing`) if a rule selected for
# a higher degree has at most as many points. On equal number of points the higher
# degree wins. The templates fall through from an empty degree to the next one, which
# is then the rule with the fewest points among all rules of degree ≥ `d`.
function _promote_higher_degree!(sel::AbstractVector)
  best = nothing   # (number of points, degree) of the best rule with degree > d
  for d in reverse(eachindex(sel))
    rule = sel[d]
    ismissing(rule) && continue
    n = length(rule.qr)
    if !isnothing(best) && best[1] <= n
      sel[d] = missing
    else
      best = (n, d)
    end
  end
  sel
end

function _failure_text(failure)
  error = isnothing(failure.error) ? "" : @sprintf(", error %.2e", failure.error)
  return "$(failure.path): $(failure.stage)$error, source $(failure.reference)"
end

function _print_generate_summary(broken, failures, missing_keys)
  println("Summary:")
  if !isempty(broken)
    println("  $(length(broken)) rule(s) with the status \"broken\" were skipped:")
    foreach(path -> println("    ", path), broken)
  end
  if isempty(failures)
    println("  all rules passed the verification")
  else
    println("  $(length(failures)) rule(s) failed the verification and were skipped:")
    foreach(failure -> println("    ", _failure_text(failure)), failures)
  end
  if !isempty(missing_keys)
    println("  bibtex keys not found in the bibliography: ", join(sort!(collect(missing_keys)), ", "))
  end
end
