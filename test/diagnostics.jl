# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Random: Random
using StaticArrays: SVector
using Test

@testset "Diagnostics" begin
  database(file) = joinpath(@__DIR__, "..", "rules", "compact", file)
  read_expanded(T, file) = expand(last(readRule(T, database(file))))

  @testset "Margin on $Ω" for (Ω, x, margin) in (
      (Line(), [0.75], 0.25),
      (Triangle(), [-1/3, -1/3], 1/3),
      (Triangle(), [0.0, 0.0], 0.0),
      (Triangle(), [0.2, 0.0], -0.1),
      (Quadrilateral(), [0.5, -0.9], 0.1),
      (Tetrahedron(), [-0.5, -0.5, -0.5], 0.25),
      (Hexahedron(), [0.0, 0.0, 1.5], -0.5),
      (Prism(), [-1/3, -1/3, 0.9], 0.1),
      (Pyramid(), [0.4, 0.0, 0.0], 0.1))
    ref = ReferenceElement(Ω)
    @test boundaryMargin(ref, x) ≈ margin atol=1e-15
    qr = QuadratureRule(Ω, 0, [SVector{length(x)}(x)], [Float64(volume(ref))])
    @test boundaryMargin(qr) ≈ margin atol=1e-15
  end

  @testset "A rule with 7 points" begin
    # degree 5, weights 9/40 and (155 ∓ √15)/1200, coordinate (6 - √15)/21
    qr = read_expanded(BigFloat, "WV15/triangle/5-7.yml")
    d = diagnostics(qr)
    @test d.accuracy == quadratureAccuracy(qr)
    @test d.min_weight ≈ (155 - sqrt(big(15))) / 1200 rtol=1e-30
    @test d.max_weight ≈ big(9)/40 rtol=1e-30
    @test d.margin ≈ 1 - 2 * (6 + sqrt(big(15))) / 21 rtol=1e-30
    @test d.efficiency == 1.0   # 21 polynomials, 7 points
    @test d.symmetry < 1e-30 && isFullySymmetric(qr)

    # the values do not depend on the reference element
    corners = [SVector{2,BigFloat}(p) for p in ((0, 0), (3, 0), (1, 2))]
    ref = ReferenceElement(Triangle, corners, facets(ReferenceElement(Triangle())), big(3.0))
    d2 = diagnostics(transform(qr, ref))
    for name in (:min_weight, :max_weight, :margin, :efficiency)
      @test d2[name] ≈ d[name] rtol=1e-30
    end
    @test d2.accuracy < 1e-30 && d2.symmetry < 1e-30
  end

  @testset "Symmetry" begin
    qr = read_expanded(Float64, "WV15/triangle/5-7.yml")
    points, weights = copy(qr.points), copy(qr.weights)
    points[1] += SVector(1e-4, 0.0)
    @test 1e-5 < symmetryResidual(QuadratureRule(Triangle(), 5, points, weights)) < 1e-3
    weights[end] += 2e-3   # the volume is 2
    @test symmetryResidual(QuadratureRule(Triangle(), 5, qr.points, weights)) ≈ 1e-3
    @test !isFullySymmetric(QuadratureRule(Triangle(), 5, qr.points, weights))
    @test isFullySymmetric(QuadratureRule(Triangle(), 5, qr.points, weights); tol=2e-3)
    @test isnothing(diagnostics(read_expanded(Float64, "WV15/prism/5-16.yml")).symmetry)

    # each point is used once: the closest point of all images exists here, but not for each of them
    qr = QuadratureRule(Line(), 0, [[-0.5], [-0.5], [0.5]], fill(2/3, 3))
    @test !isFullySymmetric(qr) && symmetryResidual(qr) ≈ 1
    @test isFullySymmetric(QuadratureRule(Line(), 0, [[-0.5], [0.5], [-0.5], [0.5]], fill(0.5, 4)))
    # nearly equal points in any order
    for δ in (1e-12, 1e-17, 0.0), order in ([1, 2, 3, 4], [4, 1, 3, 2])
      x = big"0.5"
      points = [[x], [x + δ], [-x], [-x - δ]]
      @test symmetryResidual(QuadratureRule(Line(), 0, points[order], fill(big"0.5", 4))) == 0
      points[4] = [-x]
      residual = symmetryResidual(QuadratureRule(Line(), 0, points[order], fill(big"0.5", 4)))
      @test residual ≈ δ rtol=1e-50
    end
  end

  @testset "Assign the points of two rules" begin
    distance, permutations = QuadAtlas._matching_distance, QuadAtlas._permutations
    rng = Random.MersenneTwister(1)
    for n in 1:5, k in 1:60
      # few different values give many ties
      C = k <= 30 ? rand(rng, 0:4, n, n) ./ 4 : rand(rng, n, n)
      exact = minimum(maximum(C[i, π[i]] for i in 1:n) for π in permutations(n))
      @test distance((i, j) -> C[i, j], n) == exact
      @test distance((i, j) -> C[i, j], n; limit=exact) == exact
      exact > 0 && @test distance((i, j) -> C[i, j], n; limit=prevfloat(exact)) > prevfloat(exact)
    end
  end

  @testset "Efficiency" begin
    gauss = QuadratureRule(Line(), 3, [SVector(-1/sqrt(3)), SVector(1/sqrt(3))], [1.0, 1.0])
    @test efficiency(gauss) == 1
    @test efficiency(read_expanded(Float64, "WV15/tetrahedron/5-14.yml")) == 56 / (14 * 4)
  end

  @testset "Lebesgue constant" begin
    lattice(Ω, k) = begin
      d, v = dimension(Ω), ReferenceElement(Ω).coordinates
      [(v[1] * (k - sum(I)) + sum(v[i+1] * I[i] for i in 1:d)) / k for I in Iterators.product(ntuple(_ -> 0:k, d)...) if sum(I) <= k]
    end
    constant(Ω, points; kwargs...) = lebesgueConstant(QuadratureRule(Ω, 0, points, fill(1.0, length(points))); kwargs...)

    for Ω in (Line(), Triangle(), Tetrahedron())
      @test constant(Ω, [Float64.(p) for p in lattice(Ω, 1)]) ≈ 1
    end
    @test constant(Line(), [Float64.(p) for p in lattice(Line(), 2)]; n=4) ≈ 5/4   # at ±1/2
    @test constant(Triangle(), [Float64.(p) for p in lattice(Triangle(), 2)]) ≈ 5/3
    # a finer lattice does not give a smaller value
    p3 = [Float64.(p) for p in lattice(Triangle(), 3)]
    @test constant(Triangle(), p3; n=24) <= constant(Triangle(), p3; n=48)

    @test isnothing(lebesgueConstant(read_expanded(Float64, "WV15/triangle/5-7.yml")))
    @test isnothing(lebesgueConstant(read_expanded(Float64, "WV15/hexahedron/5-14.yml")))
    @test constant(Triangle(), [SVector(x, -0.5) for x in (-0.5, 0.0, 0.25)]) == Inf
  end
end
