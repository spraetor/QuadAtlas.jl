# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The best rule for each degree in two collections, and the degrees for which the second one is worse.
#
#   julia --project=rules rules/coverage.jl [--all] [--check] <index before> <index after>
#   julia --project=rules rules/coverage.jl [--all]
#
# An argument is a file like `rules/index.tsv`, or a commit: `main` stands for `rules/index.tsv` of this commit. Without arguments, the public
# rules are compared with all rules, including `rules/external`. So the report has the degrees that would be better with the sources under review.
#
# The best rule has the fewest points among all rules with at least this degree, positive weights and all points strictly inside. Rules on
# triangles, tetrahedra, squares and cubes must be fully symmetric. This is the selection for `generated/`.
#
# With --all, all degrees are listed. With --check, the exit code is 1 if a degree is not covered any more.

include("roots.jl")
const SYMMETRIC = ("triangle", "tetrahedron", "quadrilateral", "hexahedron")

_index(text) = [split(line, '\t') for line in split(chomp(text), '\n')]

"The rows of the selection in the text of an index: the domain, degree and number of points"
function read_rules(text)
  header, rows... = _index(text)
  column(row, name) = row[findfirst(==(name), header)]
  return [(domain=String(column(row, "domain")), degree=parse(Int, column(row, "degree")), npoints=parse(Int, column(row, "npoints")))
    for row in rows if column(row, "quality") == "PI" && column(row, "status") != "broken" &&
      (!(column(row, "domain") in SYMMETRIC) || column(row, "symmetric") == "true")]
end

"The number of points of the best rule, or `nothing`"
function best(rules, domain, degree)
  points = [r.npoints for r in rules if r.domain == domain && r.degree >= degree]
  return isempty(points) ? nothing : minimum(points)
end

"The list `(domain, degree, before, after)` for all degrees of both collections"
function coverage(before, after)
  rules = [before; after]
  return [(domain, degree, best(before, domain, degree), best(after, domain, degree))
    for domain in sort!(unique(r.domain for r in rules)) for degree in 1:maximum(r.degree for r in rules if r.domain == domain)]
end

islost(before, after) = !isnothing(before) && isnothing(after)
isworse(before, after) = islost(before, after) || (!isnothing(before) && !isnothing(after) && after > before)

function report(io, table; all_degrees=false)
  println(io, "| domain | degree | before | after | |\n|---|---:|---:|---:|---|")
  for (domain, degree, before, after) in table
    all_degrees || isworse(before, after) || continue
    remark = islost(before, after) ? "lost" : isworse(before, after) ? "+$(after - before) points" : ""
    println(io, "| $domain | $degree | $(something(before, "–")) | $(something(after, "–")) | $remark |")
  end
  n = count(row -> isworse(row[3:4]...), table)
  println(io, "\n$(count(row -> islost(row[3:4]...), table)) degrees lost, $(n - count(row -> islost(row[3:4]...), table)) degrees with more points")
end

index_text(name) = isfile(name) ? read(name, String) : read(Cmd(`git show $name:rules/index.tsv`; dir=joinpath(@__DIR__, "..")), String)

function main(args)
  names = filter(!startswith("--"), args)
  length(names) in (0, 2) || (println(stderr, "Expected two index files or commits"); return false)
  public, external = joinpath(@__DIR__, "index.tsv"), joinpath(EXTERNAL_RULES, "index.tsv")
  before, after = isempty(names) ? (vcat(read_rules(read(public, String)), isfile(external) ? read_rules(read(external, String)) : []), read_rules(read(public, String))) :
    map(name -> read_rules(index_text(name)), names)
  table = coverage(before, after)
  report(stdout, table; all_degrees="--all" in args)
  return !("--check" in args && any(row -> islost(row[3:4]...), table))
end

if abspath(PROGRAM_FILE) == @__FILE__
  main(ARGS) || exit(1)
end
