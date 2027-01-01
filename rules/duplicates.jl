# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Find rules that are in several files, and check that `credits.yml` names the first publication of them.
#
#   julia --project=rules rules/duplicates.jl [--list]
#
# The rules in rules/compact and, if available, rules/external are compared. With --list, all groups of equal rules are printed.
# The exit code is 1 if there are problems. No file is changed.
#
# Two files contain the same rule if a symmetry of the domain maps the points and weights of one to the other, in any order. So
# the numbering of the vertices, the order of the points and the choice of the orbits do not matter. There are families of rules
# that depend on a parameter. Different members of such a family are different rules.

using QuadAtlas
using QuadAtlas: RuleEntry, _entry_id, _group_rules, _publication_years, _read_credits
include("roots.jl")

function read_entries(roots=rule_roots())
  files = [joinpath(dir, f) for root in roots for (dir, _, names) in walkdir(root) for f in sort(names) if endswith(f, ".yml")]
  return [RuleEntry(_entry_id(path), readRule(BigFloat, path)...) for path in files]
end

"""
    check_credits(groups, credits, years)

Compare the groups of equal rules with the credits. Returns a list of problems:

- a credit for a rule or publication that does not exist, or two credits for the same rule
- a rule from several publications without a credit
- a credited publication that is younger than another source of the same rule
- a file with the field `original`: in the database, this information is only in the credits
- files with the same rule, but different degrees
"""
function check_credits(groups, credits, years)
  problems = String[]
  year(key) = something(get(years, key, nothing), typemax(Int))
  ids(group) = join((entry.id for entry in group), ", ")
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
      length(references) > 1 &&
        push!(problems, "$(ids(group)): the same rule, but no credit. The oldest of these sources is $oldest")
    elseif year(oldest) < minimum(year, credit.first)
      push!(problems, "$(credit.rule): $oldest is older than the credited $(join(credit.first, ", "))")
    end
    allequal(entry.degree for entry in group) || push!(problems, "$(ids(group)): the same rule, but different degrees")
    append!(problems, "$(entry.id): remove the field original, it belongs to credits.yml" for entry in group if !isempty(entry.record.original))
  end
  return problems
end

function main(args)
  groups, similar = _group_rules(read_entries())
  credits, problems = _read_credits(credit_files())
  append!(problems, check_credits(groups, credits, _publication_years(joinpath(@__DIR__, "..", "references.bib"))))
  append!(problems, "$a, $b: nearly the same rule, the difference is $d" for (a, b, d) in similar)
  duplicates = filter(group -> length(group) > 1, groups)
  if "--list" in args
    first_of = Dict(credit.rule => credit.first for credit in credits)
    for group in duplicates
      i = findfirst(entry -> haskey(first_of, entry.id), group)
      println(join((entry.id for entry in group), " = "), isnothing(i) ? "" : "   first: " * join(first_of[group[i].id], ", "))
    end
  end
  foreach(println, problems)
  println("$(sum(length, groups)) files, $(length(groups)) different rules, $(length(duplicates)) of them in several files, $(length(problems)) problems")
  return isempty(problems)
end

if abspath(PROGRAM_FILE) == @__FILE__
  main(ARGS) || exit(1)
end
