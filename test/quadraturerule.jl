# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

@testset "QuadratureRule" begin
  rules_root = joinpath(@__DIR__, "..", "rules")

  @testset "Construct QuadratureRuleRule" begin
    record, cqr = readRule(joinpath(rules_root, "compact", "WV15", "triangle", "4-6.yml"))
    qr = expand(cqr)

    qr1 = QuadratureRule(domain(qr), qr.degree, qr.points)
    qr2 = QuadratureRule(domain(qr), qr.degree, qr.points, qr.weights)

    @test qr.weights ≈ qr1.weights
    @test qr.weights ≈ qr2.weights
    @test qr.points ≈ qr1.points
    @test qr.points ≈ qr2.points
  end

  @testset "Quadrature Accuracy" begin
    record, rule = readRule(joinpath(rules_root, "compact", "WV15", "triangle", "4-6.yml"))
    qr = expand(rule)
    tol = sqrt(eps(Float64))
    @test quadratureAccuracy(qr) < tol
    @test testQuadratureRule(qr; tol)
  end

  @testset "Invalid rules" begin
    line(points, weights; degree=1) = QuadratureRule(Line(), degree, points, weights)
    @test line([[-0.5], [0.5]], [1.0, 1.0]) isa QuadratureRule
    # a single weight or point must not be used for all others
    @test_throws DimensionMismatch line([[-0.5], [0.5]], [1.0])
    @test_throws DimensionMismatch line([[0.0]], [1.0, 1.0])
    @test_throws DimensionMismatch line([[-0.5], [0.0], [0.5]], [1.0, 1.0])
    @test_throws DimensionMismatch line([[0.0, 0.0]], [2.0])
    @test_throws ArgumentError line(Vector{Float64}[], Float64[])
    @test_throws ArgumentError QuadratureRule(Line(), 1, Vector{Float64}[])
    @test_throws ArgumentError line([[0.0]], [2.0]; degree=-1)
    @test_throws ArgumentError QuadratureRule(Line(), -1, [[0.0]])
    @test_throws ArgumentError line([[NaN]], [2.0])
    @test_throws ArgumentError line([[0.0]], [Inf])
    # negative weights and points outside are possible
    @test getQuality(line([[-2.0], [2.0]], [3.0, -1.0])) == :NO

    zero1, symm = orbitKind(Line(), :zero1), orbitKind(Line(), :symm_r)
    @test_throws ArgumentError CompactQuadratureRule(Line(), 1, OrbitBlock[])
    @test_throws ArgumentError CompactQuadratureRule(Line(), 1, typeof(OrbitBlock(zero1, (), 1.0))[])
    @test_throws ArgumentError CompactQuadratureRule(Line(), -1, [OrbitBlock(zero1, (), 1.0)])
    @test_throws ArgumentError CompactQuadratureRule(Line(), 1, [OrbitBlock(symm, (NaN,), 0.5)])
    @test_throws ArgumentError CompactQuadratureRule(Line(), 1, [OrbitBlock(zero1, (), Inf)])

    # the vectors can be changed later
    for change in (qr -> pop!(qr.weights), qr -> push!(qr.weights, 1.0), qr -> pop!(qr.points))
      qr = line([[-0.5], [0.5]], [1.0, 1.0])
      record = RuleRecord(qr; reference="TEST", digits=5, status="broken", note="test")
      change(qr)
      @test_throws DimensionMismatch integrate(x -> 1, qr)
      @test_throws DimensionMismatch quadratureAccuracy(qr)
      @test_throws DimensionMismatch ruleText(record, qr)
    end
  end

  @testset "Properties follow from the numbers" begin
    T = Float64
    @test boundaryTolerance(BigFloat) == boundaryTolerance(T) == 1e-12
    @test boundaryTolerance(Float32) == 4 * eps(Float32) && boundaryTolerance(Rational{Int}) == 0
    qr = QuadratureRule(Line(), 1, [[-0.5], [0.5]], [1.0, 1.0])
    @test isPI(qr) && getQuality(qr) == :PI
    qr.weights[1] = -1.0
    @test !isPositive(qr) && isInside(qr) && getQuality(qr) == :NI
    # a point on the boundary up to rounding, on all reference elements and for both signs
    for x in (1 - 1e-14, 1.0, 1 + 1e-14), qr in (QuadratureRule(Line(), 0, [[x]], [2.0]),)
      for qr1 in (qr, transform(qr, duneReferenceElement(Line())))
        @test getQuality(qr1) == :PB && !isPI(qr1)
      end
    end
    near = QuadratureRule(Line(), 0, [[1 - 1e-6]], [2.0])
    @test isInside(near) && !isInside(near; tol=1e-5) && getQuality(near; tol=1e-5) == :PB
    # published points on the boundary: the same quality in the file and for both number types
    file = joinpath(rules_root, "compact", "LJ75", "triangle", "2-4.yml")
    for S in (Float64, BigFloat)
      record, cqr = readRule(S, file)
      @test string(getQuality(expand(cqr))) == record.quality == "PB"
    end
  end

end

@testset "The same accessors for all types of rules" begin
  for id in ("WV15/triangle/5-7", "WV15/hexahedron/5-14", "WV15/pyramid/5-15"), T in (Float32, Float64)
    info = RuleAtlas()[id]
    rule = last(readRule(T, info))
    qr = expand(rule)
    for f in (domain, domaintype, dimension, degree, npoints)
      @test f(info) == f(rule) == f(qr)
    end
    @test ctype(rule) == ctype(qr) == T
    @test npoints(qr) == length(qr) && norbits(info) == norbits(rule) == length(eachorbit(rule))
  end
end
