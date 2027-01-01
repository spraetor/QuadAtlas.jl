# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Find rules that are in several files, and check that `credits.yml` names the first publication of them.
#
#   julia --project=rules rules/duplicates.jl [--list]
#
# The rules in rules/compact and, if available, rules/external are compared. With --list, all groups of equal rules are printed.
# The exit code is 1 if there are problems. No file is changed.
#
# Two files contain the same rule if a symmetry of the domain maps the points and weights of one to the other, in any order. So the numbering of the
# vertices, the order of the points and the choice of the orbits do not matter. There are families of rules
# that depend on a parameter. Different members of such a family are different rules.

using QuadAtlas
include("roots.jl")

# The largest difference of coordinates and weights of equal rules. The numbers of a source with 16 digits that were not
# refined differ by less. Different rules of the database differ by more than 1e-4.
const SAME_RULE_TOL = 1e-12

# Rules with a difference between `SAME_RULE_TOL` and this value are reported: one of them could be inaccurate.
const SIMILAR_RULE_TOL = 1e-6

const CREDIT_FIELDS = ("rule", "first", "evidence")

credit_files() = filter(isfile, [joinpath(@__DIR__, "credits.yml"), joinpath(EXTERNAL_RULES, "credits.yml")])

# --- Comparison of rules ------------------------------------------------------------------

# All affine maps x -> A*x + b of the reference element onto itself, as pairs (A, b)
function domain_symmetries(Ω)
  V = [Rational{BigInt}.(collect(v)) for v in ReferenceElement(Ω).coordinates]
  d = length(first(V))
  edges(vertices) = reduce(hcat, [v - vertices[1] for v in vertices[2:end]])
  # the first vertices that span the element
  frame = [1]
  for i in 2:length(V)
    length(frame) <= d && _rank(edges(V[[frame; i]])) == length(frame) && push!(frame, i)
  end
  inverse = inv(edges(V[frame]))
  maps = Tuple{Matrix{Rational{BigInt}},Vector{Rational{BigInt}}}[]
  for image in Iterators.product(ntuple(_ -> eachindex(V), d + 1)...)
    allunique(image) || continue
    A = edges(V[collect(image)]) * inverse
    b = V[image[1]] - A * V[frame[1]]
    Set(A * v + b for v in V) == Set(V) && push!(maps, (A, b))
  end
  return maps
end

# The number of independent columns
function _rank(A::AbstractMatrix{<:Rational})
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

const _SYMMETRIES = Dict{Any,Any}()
symmetries(Ω) = get!(() -> [(BigFloat.(A), BigFloat.(b)) for (A, b) in domain_symmetries(Ω)], _SYMMETRIES, Ω)

# Three sorted lists that are equal for equal rules: the weights, and two functions of the points, averaged over the symmetries.
# This is not a quadrature of test functions: all rules of a high degree give nearly the same value for a smooth function.
function signature(Ω, points, weights)
  c = (big"0.5", big"0.31", big"0.17")
  e = (big"-0.23", big"0.41", big"0.37")
  G = symmetries(Ω)
  average(x, c) = sum(1 / (3 + sum(c[i] * y for (i, y) in enumerate(A * x + b))) for (A, b) in G) / length(G)
  return [sort(weights); sort([average(x, c) for x in points]); sort([average(x, e) for x in points])]
end

# A rule file with its points, and its weights in unit measure
function read_entry(root, path)
  record, rule = readRule(BigFloat, path)
  qr = expand(rule)
  points, weights = collect.(qr.points), qr.weights ./ sum(qr.weights)
  id = join(splitpath(chopsuffix(relpath(path, root), ".yml")), "/")
  return (; id, record, domain = rule.domain, points, weights, signature = signature(rule.domain, points, weights))
end

comparable(a, b) = a.domain == b.domain && length(a.points) == length(b.points)
signature_distance(a, b) = maximum(abs, a.signature - b.signature)

# The largest difference of points and weights for the best symmetry, or `Inf` if the points have no partners
function rule_distance(a, b)
  comparable(a, b) || return Inf
  Q = [Float64.(y) for y in b.points]
  best = Inf
  for (A, t) in symmetries(a.domain)
    P = [A * x + t for x in a.points]
    partner = map(P) do x
      x64 = Float64.(x)
      argmin([maximum(abs, x64 - y) for y in Q])
    end
    allunique(partner) || continue
    best = min(best, Float64(max(maximum(maximum(abs, x - b.points[j]) for (x, j) in zip(P, partner)),
      maximum(abs, a.weights - b.weights[partner]))))
  end
  return best
end

same_rule(a, b; tol=SAME_RULE_TOL) = comparable(a, b) && signature_distance(a, b) <= tol && rule_distance(a, b) <= tol

"""
    group_rules(entries; tol)

Sort the entries into groups of equal rules. Returns the groups and the pairs of entries that are similar, but not equal.
"""
function group_rules(entries; tol=SAME_RULE_TOL, similar=SIMILAR_RULE_TOL)
  groups, pairs = Vector{eltype(entries)}[], Tuple{String,String,Float64}[]
  for entry in entries
    target = nothing
    for group in groups
      comparable(entry, group[1]) && signature_distance(entry, group[1]) <= similar || continue
      d = rule_distance(entry, group[1])
      d <= tol ? (target = group) : d <= similar && push!(pairs, (group[1].id, entry.id, d))
    end
    isnothing(target) ? push!(groups, [entry]) : push!(target, entry)
  end
  return groups, pairs
end

function read_entries(roots=rule_roots())
  setprecision(BigFloat, 256) do
    files = [(root, joinpath(dir, f)) for root in roots for (dir, _, names) in walkdir(root) for f in sort(names) if endswith(f, ".yml")]
    return [read_entry(root, path) for (root, path) in files]
  end
end

# --- Credits --------------------------------------------------------------------------------

# The years of the publications in `references.bib`
function publication_years(bib=joinpath(@__DIR__, "..", "references.bib"))
  years, key = Dict{String,Union{Int,Nothing}}(), ""
  for line in eachline(bib)
    entry = match(r"^\s*@\w+\s*\{\s*([^,\s]+)\s*,", line)
    year = match(r"^\s*year\s*=\s*[{\"]?\s*(\d{4})"i, line)
    isnothing(entry) || (key = String(entry[1]); years[key] = nothing)
    isnothing(year) || (years[key] = parse(Int, year[1]))
  end
  return years
end

# The entries of the credit files, and a list of problems of their format
function read_credits(files=credit_files())
  credits, problems = NamedTuple{(:rule, :first, :evidence),Tuple{String,Vector{String},String}}[], String[]
  for file in files
    for (i, item) in enumerate(something(QuadAtlas.load_file(file), []))
      valid = item isa AbstractDict && Set(keys(item)) == Set(CREDIT_FIELDS) && item["rule"] isa String && item["evidence"] isa String &&
        item["first"] isa AbstractVector && !isempty(item["first"]) && all(x -> x isa String, item["first"])
      valid ? push!(credits, (rule = item["rule"], first = String.(item["first"]), evidence = item["evidence"])) :
        push!(problems, "$(basename(file)), entry $i: expected the fields rule, first (a list of keys) and evidence")
    end
  end
  return credits, problems
end

"""
    check_credits(groups, credits, years)

Compare the groups of equal rules with the credits. Returns a list of problems:

- a credit for a rule or publication that does not exist, or two credits for the same rule
- a rule from several publications without a credit
- a credited publication that is younger than another source of the same rule
- a file where the field `original` does not agree with the credit
"""
function check_credits(groups, credits, years)
  problems = String[]
  year(key) = something(get(years, key, nothing), typemax(Int))
  group_of = Dict(entry.id => i for (i, group) in enumerate(groups) for entry in group)
  credit_of = Dict{Int,eltype(credits)}()
  for credit in credits
    unknown = filter(key -> !haskey(years, key), credit.first)
    isempty(unknown) || push!(problems, "$(credit.rule): $(join(unknown, ", ")) is not in references.bib")
    i = get(group_of, credit.rule, nothing)
    if isnothing(i)
      push!(problems, "$(credit.rule): there is a credit, but no such file")
    elseif haskey(credit_of, i)
      push!(problems, "$(credit.rule): the same rule already has a credit as $(credit_of[i].rule)")
    else
      credit_of[i] = credit
    end
  end

  for (i, group) in enumerate(groups)
    references = unique(entry.record.reference for entry in group)
    oldest = references[argmin(year.(references))]
    credit = get(credit_of, i, nothing)
    if isnothing(credit)
      if length(references) > 1
        push!(problems, "$(join((entry.id for entry in group), ", ")): the same rule, but no credit. The oldest of these sources is $oldest")
      else
        append!(problems, "$(entry.id): the field original needs a credit" for entry in group if !isempty(entry.record.original))
      end
      continue
    end
    year(oldest) < minimum(year, credit.first) &&
      push!(problems, "$(credit.rule): $oldest is older than the credited $(join(credit.first, ", "))")
    for entry in group
      expected = credit.first == [entry.record.reference] ? String[] : credit.first
      entry.record.original == expected || push!(problems,
        "$(entry.id): original is [$(join(entry.record.original, ", "))], but the credit is [$(join(credit.first, ", "))]")
    end
  end
  return problems
end

function main(args)
  entries = read_entries()
  groups, similar = group_rules(entries)
  credits, problems = read_credits()
  append!(problems, check_credits(groups, credits, publication_years()))
  append!(problems, "$a, $b: nearly the same rule, the difference is $d" for (a, b, d) in similar)
  duplicates = filter(group -> length(group) > 1, groups)
  if "--list" in args
    credited = Dict(credit.rule => credit for credit in credits)
    for group in duplicates
      credit = findfirst(entry -> haskey(credited, entry.id), group)
      println(join((entry.id for entry in group), " = "), isnothing(credit) ? "" : "   first: " * join(credited[group[credit].id].first, ", "))
    end
  end
  foreach(println, problems)
  println("$(length(entries)) files, $(length(groups)) different rules, $(length(duplicates)) of them in several files, $(length(problems)) problems")
  return isempty(problems)
end

if abspath(PROGRAM_FILE) == @__FILE__
  main(ARGS) || exit(1)
end
