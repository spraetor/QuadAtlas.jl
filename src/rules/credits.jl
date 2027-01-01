# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Comparison of rules from different sources, and the credits of their first publication. Used by the export, the
# overview of the database and the script rules/duplicates.jl.

# The largest difference of coordinates and weights of equal rules. The numbers of a source with 16 digits that were not
# refined differ by less. Different rules of the database differ by more than 1e-4.
const SAME_RULE_TOL = 1e-12

# Rules with a difference between `SAME_RULE_TOL` and this value are reported: one of them could be inaccurate.
const SIMILAR_RULE_TOL = 1e-6

# All affine maps x -> A*x + b of the reference element onto itself, as pairs (A, b). The numbers are exact.
function _domain_symmetries(Ω::AbstractDomain)
  V = [Rational{BigInt}.(collect(v)) for v in ReferenceElement(Ω).coordinates]
  d = length(first(V))
  edges(vertices) = reduce(hcat, [v - vertices[1] for v in vertices[2:end]])
  # the first vertices that span the element
  frame = [1]
  for i in 2:length(V)
    length(frame) <= d && _exact_rank(edges(V[[frame; i]])) == length(frame) && push!(frame, i)
  end
  inverse = inv(edges(V[frame]))
  maps = Tuple{Matrix{Float64},Vector{Float64}}[]
  for image in Iterators.product(ntuple(_ -> eachindex(V), d + 1)...)
    allunique(image) || continue
    A = edges(V[collect(image)]) * inverse
    b = V[image[1]] - A * V[frame[1]]
    Set(A * v + b for v in V) == Set(V) || continue
    A64, b64 = Float64.(A), Float64.(b)
    A64 == A && b64 == b || error("The symmetries of $Ω are not exact in Float64")
    push!(maps, (A64, b64))
  end
  return maps
end

# The number of independent columns
function _exact_rank(A::AbstractMatrix{<:Rational})
  A, r = copy(A), 0
  for j in axes(A, 2)
    p = findfirst(!iszero, A[r+1:end, j])
    isnothing(p) && continue
    r += 1
    A[[r, r + p - 1], :] = A[[r + p - 1, r], :]
    for i in r+1:size(A, 1)
      A[i, :] -= A[i, j] / A[r, j] * A[r, :]
    end
  end
  return r
end

const _SYMMETRIES = Dict{AbstractDomain,Vector{Tuple{Matrix{Float64},Vector{Float64}}}}()
const _SYMMETRIES_LOCK = ReentrantLock()
_symmetries(Ω::AbstractDomain) = lock(() -> get!(() -> _domain_symmetries(Ω), _SYMMETRIES, Ω), _SYMMETRIES_LOCK)

# A rule on its canonical reference element that can be compared with others. The weights are in unit measure. The signature is
# computed when it is needed the first time.
mutable struct RuleEntry
  const id::String              # <reference>/<domain>/<name>
  const record::RuleRecord
  const domain::AbstractDomain
  const degree::Int
  const points::Vector{Vector{BigFloat}}
  const weights::Vector{BigFloat}
  const rule::Union{Nothing,CompactQuadratureRule}
  signature::Union{Nothing,Vector{Vector{BigFloat}}}
end

RuleEntry(id, record, Ω, degree, points, weights, rule=nothing) =
  RuleEntry(id, record, Ω, degree, [BigFloat.(collect(x)) for x in points], BigFloat.(weights) ./ sum(BigFloat.(weights)), rule, nothing)

function RuleEntry(id::AbstractString, record::RuleRecord, rule::CompactQuadratureRule)
  qr = expand(rule)
  return RuleEntry(id, record, rule.domain, rule.degree, qr.points, qr.weights, rule)
end

# The path below the directory of the database, without the extension
_entry_id(path) = chopsuffix(join(last(splitpath(path), 3), "/"), ".yml")

# Three sorted lists that are equal for equal rules: the weights, and two functions of the points, averaged over the symmetries.
# This is not a quadrature of test functions: all rules of a high degree give nearly the same value for a smooth function.
function _signature(a::RuleEntry)
  isnothing(a.signature) || return a.signature
  c = (big"0.5", big"0.31", big"0.17")
  e = (big"-0.23", big"0.41", big"0.37")
  G = _symmetries(a.domain)
  average(x, c) = sum(1 / (3 + sum(c[i] * y for (i, y) in enumerate(A * x + b); init=big"0.0")) for (A, b) in G) / length(G)
  return a.signature = [sort(a.weights), sort([average(x, c) for x in a.points]), sort([average(x, e) for x in a.points])]
end

_comparable(a::RuleEntry, b::RuleEntry) = a.domain == b.domain && length(a.points) == length(b.points)
_signature_distance(a::RuleEntry, b::RuleEntry) = maximum(maximum(abs, x - y) for (x, y) in zip(_signature(a), _signature(b)))

"""
    _rule_distance(a::RuleEntry, b::RuleEntry; limit=Inf)

The largest difference of the points and weights of two rules of the same domain, for the best symmetry of the domain and
the best order of the points. If this is larger than `limit`, the result is only a lower bound that is also larger than `limit`.
"""
function _rule_distance(a::RuleEntry, b::RuleEntry; limit::Real=Inf)
  _comparable(a, b) || return Inf
  n = length(a.points)
  Q, v, w = [Float64.(y) for y in b.points], Float64.(a.weights), Float64.(b.weights)
  best = Inf
  for (A, t) in _symmetries(a.domain)
    P = [A * x + t for x in a.points]
    P64 = [Float64.(x) for x in P]
    cost(i, j) = Float64(mapreduce(abs, max, P[i] - b.points[j]; init=abs(a.weights[i] - b.weights[j])))
    nearest(i) = argmin(j -> mapreduce(abs, max, P64[i] - Q[j]; init=abs(v[i] - w[j])), 1:n)
    best = min(best, _matching_distance(cost, n; limit=min(limit, best), nearest))
  end
  return best
end

# Two files contain the same rule if a symmetry of the domain maps one to the other, for any order of the points
_same_rule(a::RuleEntry, b::RuleEntry; tol::Real=SAME_RULE_TOL) =
  _comparable(a, b) && _signature_distance(a, b) <= tol && _rule_distance(a, b; limit=tol) <= tol

"""
    _group_rules(entries; tol, similar)

Sort the entries into groups of equal rules. Returns the groups and the pairs of entries that are similar, but not equal.
"""
function _group_rules(entries::AbstractVector{RuleEntry}; tol::Real=SAME_RULE_TOL, similar::Real=SIMILAR_RULE_TOL)
  groups, pairs = Vector{RuleEntry}[], Tuple{String,String,Float64}[]
  candidates = Dict{Tuple{AbstractDomain,Int},Vector{Vector{RuleEntry}}}()
  for entry in entries
    same_size = get!(() -> Vector{RuleEntry}[], candidates, (entry.domain, length(entry.points)))
    target = nothing
    for group in same_size
      _signature_distance(entry, group[1]) <= similar || continue
      d = _rule_distance(entry, group[1]; limit=similar)
      d <= tol ? (target = group) : d <= similar && push!(pairs, (group[1].id, entry.id, d))
    end
    if isnothing(target)
      push!(groups, [entry])
      push!(same_size, groups[end])
    else
      push!(target, entry)
    end
  end
  return groups, pairs
end

# An entry of a file `credits.yml`
const RuleCredit = NamedTuple{(:rule, :first, :evidence),Tuple{String,Vector{String},String}}

# The entries of the credit files, and a list of problems of their format
function _read_credits(files)
  credits, problems = RuleCredit[], String[]
  for file in files, (i, item) in enumerate(something(load_file(file), []))
    valid = item isa AbstractDict && Set(keys(item)) == Set(("rule", "first", "evidence")) && item["rule"] isa String &&
      item["evidence"] isa String && item["first"] isa AbstractVector && !isempty(item["first"]) && all(x -> x isa String, item["first"])
    valid ? push!(credits, (rule = item["rule"], first = String.(item["first"]), evidence = item["evidence"])) :
      push!(problems, "$(basename(file)), entry $i: expected the fields rule, first (a list of keys) and evidence")
  end
  return credits, problems
end

# The credits of the published database
_default_credits() = [normpath(joinpath(@__DIR__, "..", "..", "rules", "credits.yml"))]

# The credits with the rules they are for
const CreditTable = Vector{Tuple{RuleCredit,RuleEntry}}

"""
    _credit_table(files)

Read credit files and the rules they are for. The rule files are in the directory `compact` next to one of the credit files.
"""
function _credit_table(files)
  credits, problems = _read_credits(files)
  isempty(problems) || throw(ArgumentError(join(problems, "\n")))
  table = CreditTable()
  for credit in credits
    paths = [joinpath(dirname(file), "compact", split(credit.rule, "/")...) * ".yml" for file in files]
    i = findfirst(isfile, paths)
    isnothing(i) && throw(ArgumentError("There is a credit for the rule $(credit.rule), but no such file"))
    push!(table, (credit, RuleEntry(credit.rule, readRule(BigFloat, paths[i])...)))
  end
  return table
end

# The first publications of a rule: from the credits, otherwise from the file. Empty if only the source of the file is known.
function _first_publications(entry::RuleEntry, table::CreditTable)
  for (credit, credited) in table
    _same_rule(entry, credited) && return credit.first
  end
  return entry.record.original
end

# The years of the publications in a BibTeX file, `nothing` if there is none
function _publication_years(bib::AbstractString)
  years, key = Dict{String,Union{Int,Nothing}}(), ""
  for line in eachline(bib)
    entry = match(r"^\s*@\w+\s*\{\s*([^,\s]+)\s*,", line)
    year = match(r"^\s*year\s*=\s*[{\"]?\s*(\d{4})"i, line)
    isnothing(entry) || (key = String(entry[1]); years[key] = nothing)
    isnothing(year) || (years[key] = parse(Int, year[1]))
  end
  return years
end
