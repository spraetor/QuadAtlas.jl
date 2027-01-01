# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Convert the 24-point rule of degree 10 on the triangle by Xiao and Gimbutas [XG10].
#
# Input:  table6.txt, the rows of Table 6 of the article as text: x, y and the weight of one point
#         per orbit, on the equilateral triangle. The file is not in this repository.
# Output: `convert_table6(table, file)` maps the points from the equilateral reference triangle,
#         optimizes the rule and writes it to `file`. The weights are computed from the points.
#         The rule in rules/compact/XG10/triangle/10-24.yml was refined further since.
#
#   julia --project=rules -L rules/import/XG10/convert_triangle.jl
#   julia> convert_table6("rules/data/XG10/table6.txt", "10-24.yml")

using QuadAtlas
using NonlinearSolve: NonlinearSolve
using QuadAtlas: barycentricCoordinates
using StaticArrays: SVector

# The points in the rows with three numbers. All other lines are text.
function read_table6(table::AbstractString)
    rows = [tryparse.(BigFloat, split(replace(line, '−' => '-'))) for line in eachline(table)]
    points = [SVector{2,BigFloat}(row[1], row[2]) for row in rows if length(row) == 3 && !any(isnothing, row)]
    length(points) == 14 || error("Expected 14 points in $table, got $(length(points))")
    return points
end

function convert_table6(table::AbstractString, file::AbstractString)
    points = read_table6(table)
    ref1=ReferenceElement(Triangle, SVector{2,BigFloat}[[-1,-1/sqrt(big(3))], [0,2/sqrt(big(3))], [1,-1/sqrt(big(3))]],
      [[1,2], [1,3], [2,3]], 3/sqrt(big(3)))
    ref2=ReferenceElement(Triangle, SVector{2,BigFloat}[[-1,-1], [1,-1], [-1,1]],
      [[1,2], [1,3], [2,3]], BigFloat(2))
    geo=MultiLinearGeometry(ref1,ref2.coordinates)
    coordinates=map(x->barycentricCoordinates(Triangle(), geo(x)), points)
    # A point with x = 0 is on the axis of the reflection. The others stand for a pair of points.
    m13, plain = orbitKind(Triangle(), :m13), orbitKind(Triangle(), :plain)
    kinds = [iszero(x[1]) ? plain : m13 for x in points]
    orbits = [OrbitBlock(kind, compact(kind, λ; atol=1e-10)) for (kind, λ) in zip(kinds, coordinates)]
    cqr = CompactQuadratureRule(Triangle(), 10, orbits)
    qr = expand(cqr)
    @assert testWeights(qr; tol=BigFloat(sqrt(eps(Float64))))
    @assert testQuadratureRule(qr; tol=BigFloat(sqrt(eps(Float64))))

    ocqr = optimize(cqr; show_trace=true).rule
    oqr = expand(ocqr)
    @assert testWeights(oqr)
    @assert testQuadratureRule(oqr)

    cqr2 = ocqr
    qr2 = expand(cqr2)
    @assert testWeights(qr2)
    @assert testQuadratureRule(qr2)

    writeRule(file, RuleRecord(cqr2; reference="XG10", locator="Table 6", status="refined", digits=33), cqr2)
end
