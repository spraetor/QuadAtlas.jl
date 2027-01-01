# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The documentation is in src/export.jl
function generate(
  template::AbstractString,
  rules::AbstractVector,
  out_dir::AbstractString;
  domains = nothing,
  bib = joinpath(@__DIR__,"..","references.bib"),
  refOut = (domain) -> ReferenceElement(domain),
  strict::Bool = false,
  precision::Integer = 32,
  tol::Real = BROKEN_RULE_ACCURACY,
  extra_fields::AbstractDict = Dict()
)
  precision + 1 <= Base.precision(BigFloat) * log10(2) ||
    throw(ArgumentError("BigFloat has $(Base.precision(BigFloat)) bits. This is not enough for $precision digits after the decimal point, use `setprecision`."))
  all(rule -> rule isa RuleInfo || rule isa Pair{<:Integer,RuleInfo}, rules) ||
    throw(ArgumentError("The rules must be a list of `RuleInfo` or of pairs `degree => info`, see `selectRules`."))
  selection = Pair{Int,RuleInfo}[rule isa RuleInfo ? rule.degree => rule : rule for rule in rules]
  domains = isnothing(domains) ? unique(info.domain for (_, info) in selection) : collect(domains)
  for (_, info) in selection
    info.domain in domains || throw(ArgumentError("The rule $(info.id) is selected, but its domain is not in `domains`."))
  end
  foreach(domain -> _degree_table([rule for rule in selection if rule[2].domain == domain]), domains)   # errors before the long computation

  bibFile = Filesystem.isfile(bib) ? BibParser.parse_file(bib) : Dict()
  missing_keys = Set{String}()
  function bibliography(key::AbstractString)
    haskey(bibFile, key) && return BibFormatter.format(bibFile[key], fmt=:text)
    push!(missing_keys, key)
    return key
  end

  failures = NamedTuple{(:id, :stage, :error, :reference), Tuple{String,Symbol,Union{Nothing,Float64},String}}[]
  function fail(info, stage, error=nothing)
    push!(failures, (; id = info.id, stage, error, reference = info.reference))
    println("  -> error(", _failure_text(last(failures)), ")")
    return nothing
  end
  function check(qr, info, stage, is_wrong=_is_broken)
    vol = volume(qr.ref)
    error = abs(sum(qr.weights) - vol) / vol
    is_wrong(error) && return (fail(info, Symbol(stage, :_weights), error); false)
    error = quadratureAccuracy(qr)
    is_wrong(error) && return (fail(info, Symbol(stage, :_polynomials), error); false)
    return true
  end

  # The fields of a rule for the templates, or `nothing` if a check fails
  function convert(info)
    println("Checking $(info.id)")
    info.degree == 0 && return fail(info, :degree_zero)
    record, rule = readRule(BigFloat, info)
    qr = rule isa CompactQuadratureRule ? expand(rule) : rule
    check(qr, info, :expand) || return nothing
    qr = transform(qr, refOut(info.domain))
    check(qr, info, :transform) || return nothing
    # the numbers as they are written
    output = _output_rule(qr, precision)
    check(output, info, :output, error -> !(error <= tol)) || return nothing
    data = _template_data(qr, precision)
    data["quality"] == string(info.quality) || return fail(info, :output_quality)
    data["symmetric"] == (ismissing(info.symmetric) ? "unknown" : string(info.symmetric)) || return fail(info, :output_symmetry)

    data["id"], data["margin"], data["amplification"] = info.id, info.margin, info.amplification
    accuracy = QuadAtlas._format_number(parse(BigFloat, data["accuracy"]), 2)
    data["comment"] = join(("$key = $value" for (key, value) in ("dim" => data["dim"], "degree" => info.degree, "npoints" => data["npoints"],
      "quality" => data["quality"], "symmetric" => data["symmetric"], "accuracy" => accuracy)), ", ")
    data["reference"], data["reference_key"] = bibliography(info.reference), info.reference
    # Only list first publications that differ from the source of the coefficients
    data["original_keys"] = filter(!=(info.reference), info.original)
    data["original"] = String[bibliography(key) for key in data["original_keys"]]
    data["note"] = record.note
    for (key, value) in extra_fields
      get!(data, string(key), value)
    end
    return data
  end

  converted = Dict{String,Any}(info.id => convert(info) for info in unique(last, selection) .|> last)
  if strict && !isempty(failures)
    _print_generate_summary(failures, missing_keys)
    error("$(length(failures)) quadrature rule(s) failed the verification, no files were written:\n  ",
      join((_failure_text(f) for f in failures), "\n  "))
  end
  filter!(rule -> !isnothing(converted[rule[2].id]), selection)

  tmpl = Template(
    template;
    config=Dict(
      "autoescape" => false,
      "autospace" => false,
      "lstrip_blocks" => false,
      "trim_blocks" => false,
    ),
  )

  println("Generating the output files")
  tables = Dict{Symbol,Vector{Union{RuleInfo,Missing}}}()
  outputs = Pair{String,String}[]
  for domain in domains
    D = Symbol(domain)
    table = tables[D] = _degree_table([rule for rule in selection if rule[2].domain == domain])
    data_table = Any[ismissing(info) ? missing : converted[info.id] for info in table]

    data = Dict(
      :domain => uppercasefirst(string(D)),
      :date => Libc.strftime("%Y-%m-%d", time()),
      :dim => dimension(domain),
      :region => uppercasefirst(region(domain)),
      :maxdegree => length(table),
      :rules => data_table,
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

  _print_generate_summary(failures, missing_keys)
  return (failures = failures, tables = tables)
end

# The table of the rules of one domain: the entry `d` is the rule for degree `d`, or `missing` if it is the same as the next one. The templates
# use the next rule then. Degrees that are not in the selection also have the next rule.
function _degree_table(selection)
  table = Vector{Union{RuleInfo,Missing}}(missing, maximum(info.degree for (_, info) in selection; init=0))
  for (degree, info) in selection
    degree <= info.degree || throw(ArgumentError("The rule $(info.id) is selected for degree $degree, but it has only degree $(info.degree)."))
    degree == 0 && continue   # the templates use the first rule
    ismissing(table[degree]) || table[degree].id == info.id ||
      throw(ArgumentError("Two rules are selected for degree $degree: $(table[degree].id) and $(info.id)."))
    table[degree] = info
  end
  for (_, info) in selection
    info.degree > 0 && ismissing(table[info.degree]) && (table[info.degree] = info)
  end
  next = nothing
  for degree in reverse(eachindex(table))
    ismissing(table[degree]) && continue
    table[degree].id == next ? (table[degree] = missing) : (next = table[degree].id)
  end
  return table
end

function _failure_text(failure)
  error = isnothing(failure.error) ? "" : @sprintf(", error %.2e", failure.error)
  return "$(failure.id): $(failure.stage)$error, source $(failure.reference)"
end

function _print_generate_summary(failures, missing_keys)
  println("Summary:")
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
