# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Convert a rule from the tables of Papanicolopulos [Pap16] and refine it.
#
# Input:  fullsymmetry.txt or rotationalsymmetry.txt, the ancillary files of the arXiv preprint. They
#         are not in this repository.
# Output: `convert_table_rule(table, degree, npoints, file)` writes the rule to `file`. The rules 12-31
#         and 22-94 in rules/external/compact/Pap16/triangle were created with this script.
#
#   julia --project=rules -L rules/import/Pap16/convert_table.jl

using QuadAtlas

# The orbits of a rule in a table. The first column is the weight, relative to the area, the others are
# the areal coordinates of one point of each orbit.
function read_table_rule(table::AbstractString, degree::Integer, npoints::Integer)
  tri = Triangle()
  even = occursin("rotational", basename(table))   # only even permutations of the coordinates
  lines = readlines(table)
  start = findfirst(l -> occursin(Regex("^degree:\\s*$degree\\s+points:\\s*$npoints\\s"), l), lines)
  isnothing(start) && error("There is no rule with degree $degree and $npoints points in $table")
  orbits = OrbitBlock[]
  for line in Iterators.takewhile(l -> !isempty(strip(l)) && !startswith(l, "degree:"), lines[start+1:end])
    w, x... = parse.(BigFloat, split(line))
    pairs = [(i, j) for (i, j) in ((1, 2), (1, 3), (2, 3)) if x[i] == x[j]]
    push!(orbits, length(pairs) == 3 ? OrbitBlock(orbitKind(tri, :s3), (), w) :
                  length(pairs) == 1 ? OrbitBlock(orbitKind(tri, :s21), (x[only(pairs)[1]],), w) :
                  OrbitBlock(orbitKind(tri, even ? :a3 : :s111), (x[1], x[2]), w))
  end
  rule = CompactQuadratureRule(tri, degree, orbits)
  @assert length(expand(rule)) == npoints
  return rule
end

function convert_table_rule(table::AbstractString, degree::Integer, npoints::Integer, file::AbstractString; digits::Integer=65)
  setprecision(BigFloat, 512) do
    rule = read_table_rule(table, degree, npoints)
    refined = refine(rule).rule
    println("$degree-$npoints: error ", Float64(quadratureAccuracy(expand(rule))), " -> ", Float64(quadratureAccuracy(expand(refined))),
            ", largest change ", Float64(maximum(abs, orbitParameters(refined) - orbitParameters(rule))))
    writeRule(file, RuleRecord(refined; reference="Pap16", status="refined", digits), refined)
  end
end
