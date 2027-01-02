# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas: LegacyCompactWeights, UnitMeasureWeights, encodeWeight, decodeWeight, weightFactor, getOrbitWeights

# The factors of the legacy convention are part of the rule files of version 1: do not change
# this table.
@testset "Weight conventions" begin
  legacy = [Point() => 1, Line() => 1, Triangle() => 2, Quadrilateral() => 1,
    Tetrahedron() => 4//3, Hexahedron() => 1, Prism() => 2, Pyramid() => 1]
  for (Ω, factor) in legacy
    vol = volume(ReferenceElement(Ω))
    @test weightFactor(LegacyCompactWeights(), Ω) === Rational{Int}(factor)
    @test weightFactor(UnitMeasureWeights(), Ω) === Rational{Int}(vol)
    @test decodeWeight(UnitMeasureWeights(), Ω, 1//1) == vol
    for convention in (LegacyCompactWeights(), UnitMeasureWeights()), T in (Float32, Float64, BigFloat, Rational{Int})
      w = T(3//8)
      @test (@inferred decodeWeight(convention, Ω, w)) isa T
      @test (@inferred encodeWeight(convention, Ω, w)) isa T
      @test encodeWeight(convention, Ω, decodeWeight(convention, Ω, w)) ≈ w
    end
  end

  # a rule with a single point on every domain where the centre is an orbit without parameters
  for Ω in (Line(), Triangle(), Quadrilateral(), Tetrahedron(), Hexahedron(), Prism())
    vol = Float64(volume(ReferenceElement(Ω)))
    w = 1.0
    centre = OrbitBlock(first(orbitCatalog(Ω)), (), w)
    rule = CompactQuadratureRule(Ω, 1, [centre])
    qr = expand(rule)
    @test qr.weights ≈ [vol]
    @test getCompactWeights(rule) ≈ [w]
    @test orbitWeights(refine(withoutWeights(rule)).rule) ≈ [w]
  end
end

@testset "Compute quadrature weights" begin
  rules_root = joinpath(@__DIR__, "..", "rules")

  record, cqr = readRule(joinpath(rules_root, "compact", "WV15", "triangle", "4-6.yml"))
  qr = expand(cqr)

  @testset "Weights of compact rule" begin
    # without weights, they are computed when the rule is expanded
    @test hasWeights(cqr) && !hasWeights(withoutWeights(cqr))
    @test expand(withoutWeights(cqr)).weights ≈ qr.weights
    @test orbitParameters(withoutWeights(cqr)) == orbitParameters(cqr)

    ow = getOrbitWeights(cqr)
    cw = getCompactWeights(cqr)
    @test length(ow) == length(cw) == length(eachorbit(cqr))
    @test [decodeWeight(UnitMeasureWeights(), cqr.domain, w) for w in cw] ≈ ow
    @test cw ≈ orbitWeights(cqr)
    @test orbitWeights(withWeights(withoutWeights(cqr), cw)) == cw
    @test_throws ArgumentError orbitWeights(withoutWeights(cqr))
    @test_throws DimensionMismatch withWeights(cqr, [1.0; cw])
  end

  @testset "Weights of expanded rule" begin
    w1 = getWeights(domain(qr), qr.degree, qr.points)
    w2 = getWeights(qr.ref, qr.degree, qr.points)
    @test w1 ≈ w2
    @test w1 ≈ qr.weights

    w3 = getWeights(Float64, domain(qr), qr.degree, qr.points)
    w4 = getWeights(Float64, qr.ref, qr.degree, qr.points)
    @test w1 ≈ w3
    @test w1 ≈ w4
  end
end
