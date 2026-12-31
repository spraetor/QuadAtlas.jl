# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Convert the 14-point rule of degree 7 on the triangle by Gunther [Gun75].
#
# Input:  a text file with the published numbers, not in this repository. A line has either the
#         two numbers t and the weight of the point (t,t), or the three numbers x, y and the
#         weight of the points (x,y) and (y,x). Lines starting with # are comments.
# Output: `gun75(table, file)` optimizes the rule and writes it to `file`
#         (in the database: rules/compact/Gun75/triangle/7-14.yml).
#
#   julia --project=rules -L rules/import/Gun75/convert.jl
#   julia> gun75("rules/external/import/Gun75/table.txt", "7-14.yml")

using QuadAtlas
using NonlinearSolve: NonlinearSolve
using StaticArrays: SVector

function gun75(table, file)
  # Q = sum_{i=1}^4 wt_i * f(t_i,t_i) + sum_{j=1}^5 wxy_j * (f(x_j,y_j) + f(y_j,x_j))
  rows = [parse.(Float64, split(line)) for line in eachline(table) if !startswith(line, '#')]
  axis, pairs = filter(row -> length(row) == 2, rows), filter(row -> length(row) == 3, rows)
  length(axis) == 4 && length(pairs) == 5 || error("Expected 4 points on the axis and 5 pairs of points in $table")
  t, wt = first.(axis), last.(axis)
  xy, wxy = [row[k] for row in pairs, k in 1:2], last.(pairs)

  refIn = ReferenceElement(Triangle, SVector{2,Rational}[[0,0], [1,0], [0,1]],
    [[1,2], [1,3], [2,3]], 1//2)

  m23 = orbitKind(Triangle(), :m23)
  plain = orbitKind(Triangle(), :plain)
  # The published weights sum up to the area 1/2 of the unit triangle.
  scale = volume(ReferenceElement(Triangle())) // volume(refIn)
  compact_weight(w) = encodeWeight(UnitMeasureWeights(), Triangle(), w * scale)
  orbits = OrbitBlock[]

  for i in axes(xy,1)
    λ = barycentricCoordinates(refIn, xy[i,:])
    push!(orbits, OrbitBlock(m23, compact(m23, λ), compact_weight(wxy[i])))
  end

  for i in eachindex(t)
    λ = barycentricCoordinates(refIn, SVector{2,BigFloat}((t[i],t[i])))
    push!(orbits, OrbitBlock(plain, compact(plain, λ), compact_weight(wt[i])))
  end

  cqr = CompactQuadratureRule(Triangle(), 7, orbits)
  qr = expand(cqr)
  println(length(qr.points))
  @assert testWeights(qr; tol=sqrt(eps(Float64)))
  @assert testQuadratureRule(qr; tol=sqrt(eps(Float64)))

  ocqr = optimize(cqr; show_trace=true).rule
  oqr = expand(ocqr)
  @assert testWeights(oqr)
  @assert testQuadratureRule(oqr)

  writeRule(file, RuleRecord(ocqr; reference="Gun75", status="refined", digits=33), ocqr)
end
