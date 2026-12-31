# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using StaticArrays: @SVector
isdefined(@__MODULE__, :positional_rule) || include("positional.jl")

const F = Float64

function test_quadrature_rule(qr::QuadratureRule{Ω,T,P}) where {Ω,T,P}
  polyset = JacobiPolySet(domain(qr),qr.degree)
  @test sum(qr.weights) ≈ volume(ReferenceElement(domain(qr)))
  max_error = zero(T)
  for (f,I) in zip(polyset.basis, polyset.integrals)
    Q = sum(qr.weights .* f.(qr.points))
    @test Q ≈ I atol=sqrt(eps(T))
    max_error = max(max_error, abs(Q-I))
  end
  return max_error
end

tri = Triangle()
line = Line()

let
  cqr = positional_rule(line, 1, [1,0], F[], F[2.0])
  qr = expand(cqr)

  @test getQuality(qr) == :PI

  cqr2 = positional_rule(line, 1, [1,0], F[])
  qr2 = expand(cqr2)

  @test qr.weights ≈ qr2.weights
  test_quadrature_rule(qr)
  test_quadrature_rule(qr2)
end

let
  cqr = positional_rule(tri, 1, [0,1,0], F[0.0], F[1/3])
  qr = expand(cqr)

  @test getQuality(qr) == :PB

  cqr2 = positional_rule(tri, 1, [0,1,0], F[0.0])
  qr2 = expand(cqr2)

  @test qr.weights ≈ qr2.weights
  test_quadrature_rule(qr)
end

let
  cqr = positional_rule(tri, 2, [1,2,0], F[0.5,0.0], F[0.45,2/15,0.05])
  qr = expand(cqr)

  cqr2 = positional_rule(tri, 2, [1,2,0], F[0.5,0.0])
  qr2 = expand(cqr2)

  test_quadrature_rule(qr)
  test_quadrature_rule(qr2)
  # @test qr.weights ≈ qr2.weights
end

for name in ("2-3", "4-6", "5-7")
  # the stored weights, and weights computed from the points
  _, cqr = readRule(F, joinpath(pkgdir(QuadAtlas), "rules/compact/WV15/triangle/$name.yml"))
  test_quadrature_rule(expand(cqr))
  test_quadrature_rule(expand(withoutWeights(cqr)))
end

let
  cqr = positional_rule(Tetrahedron(), 14, [0, 5, 0, 4, 7],
  F[ 0.3272533625238485639093096692685289,
     0.0447613044666850808837942096478842,
     0.0861403311024363536537208740298857,
     0.2087626425004322968265357083976176,
     0.0141049738029209600635879152102928,
     0.1021653241807768123476692526982584,
     0.5739463675943338202814002893460107,
     0.4075700516600107157213295651301783,
     0.0922278701390201300000000000000000,
     0.0156640007402803585557586709578084,
     0.7012810959589440327139967673208426,
     0.2254963562525029053780724154201103,
     0.4769063974420887115860583354107011,
     0.3905984281281458000000000000000000,
     0.2013590544123922168123077327235092,
     0.0161122880710300298578026931548371,
     0.1061350679989021455556139029848079,
     0.0327358186817269284944004077912660,
     0.0035979076537271666907971523385925,
     0.5636383731697743896896816630648502,
     0.2302920722300657454502526874135652,
     0.1907199341743551862712487790637898,
     0.3676255095325860844092206775991167,
     0.2078851380230044950717102125250735,
     0.3312104885193449000000000000000000,
     0.7192323689817295295023401840796991,
     0.1763279118019329762157993033636973,
     0.0207602362571310090754973440611644,
     0.5278249952152987298409240075817276,
     0.4372890892203418165526238760841918,
     0.0092201651856641949463177554949220,
     0.5483674544948190728994910505607746,
     0.3447815506171641228703671870920331,
     0.0867217283322215394629438740085828 ])
  qr = expand(cqr)
  @test length(qr) == 236
  test_quadrature_rule(qr)
end

let
  # Exactly representable orbit parameters on triangle should be optimizer fixed points.
  cqr = positional_rule(tri, 1, [0,1,0], F[0.0])
  oqr = optimize(cqr)
  @test orbitParameters(cqr) ≈ orbitParameters(oqr) atol=1e-12
end

let
  # Another minimal case with binary-representable values.
  cqr = positional_rule(tri, 2, [1,2,0], F[0.5,0.0])
  oqr = optimize(cqr)
  @test orbitParameters(cqr) ≈ orbitParameters(oqr) atol=1e-12
end

let
  # Solver kwargs should be forwarded to the selected LM constructor.
  cqr = positional_rule(tri, 1, [0,1,0], F[0.0])
  oqr = optimize(cqr; solver=:lm, disable_geodesic=Val(true))
  @test orbitParameters(cqr) ≈ orbitParameters(oqr) atol=1e-12
end

let F = Float64
  # Test the optimization on a more advanced example
  cqr = positional_rule(tri, 5, [1,2,0],
  F[ 4.7014206410e-01,
     1.0128650732e-01])
  qr = expand(cqr)

  ocqr = optimize(cqr)
  oqr = expand(ocqr)

  @test getProperties(qr) == getProperties(oqr)
  @test orbitParameters(cqr) ≈ orbitParameters(ocqr) atol=1e-9

  test_quadrature_rule(oqr)
end

let F = Float64
  # Exercise an alternate solver with a forwarded keyword argument.
  cqr = positional_rule(tri, 5, [1,2,0],
  F[ 4.7014206410e-01,
     1.0128650732e-01])
  oqr = expand(optimize(cqr; solver=:str, nlsolve_update_rule=Val(true)))
  test_quadrature_rule(oqr)
end


let domain = Quadrilateral()
  # Test compact rules on a Quadrilateral
  cqr = positional_rule(domain, 5, [0,1,1],
    F[ 6.83130051063973225548e-01,
       8.81917103688196863500e-01 ])
  qr = expand(cqr)
  test_quadrature_rule(qr)
end

let domain = Tetrahedron()
  # Test compact rules on a Tetrahedron
  cqr = positional_rule(domain, 5, [0,2,1,0],
    F[ 3.10885919263300609797e-01,
       9.27352503108912264023e-02,
       4.55037041256496494918e-02 ])
  qr = expand(cqr)
  test_quadrature_rule(qr)
end

let domain = Pyramid()
  # Test compact rules on a Pyramid
  cqr = positional_rule(domain, 5, [3,1,2,0],
    F[ 4.59715761565013385861e-01,
      -3.99197958372461985933e-01,
      -9.99999987016455692414e-01,
       7.06526031546324574207e-01,
      -7.50000000000000000000e-01,
       7.05117122778827601810e-01,
      -8.77776185875954071084e-01,
       4.32882864103540976850e-01,
      -1.52797325760550388420e-01 ])
  qr = expand(cqr)
  test_quadrature_rule(qr)
end

let domain = Prism()
  # Test compact rules on a Prism
  cqr = positional_rule(domain, 5, [1,0,1,2,0,0],
    F[ 4.87299964550245666116e-01,
       4.45598104670372003762e-01,
       8.71002934865444052729e-01,
       1.00858945982708530915e-01,
       5.70426980705159272061e-01 ])
  qr = expand(cqr)
  test_quadrature_rule(qr)
end

let domain = Hexahedron()
  # Test compact rules on a Hexahedron
  cqr = positional_rule(domain, 5, [0,1,1,0,0,0,0],
    F[ 7.95822425754221463264e-01,
       7.58786910639328146269e-01 ])
  qr = expand(cqr)
  test_quadrature_rule(qr)
end

@testset "refine" begin
  setprecision(BigFloat, 256) do
    # symmetric 7-point degree-5 rule, positions given to 10 digits only
    cqr = positional_rule(tri, 5, [1,2,0], BigFloat[big"1.012865073e-01", big"4.701420641e-01"])
    @test quadratureAccuracy(expand(cqr)) > big"1e-12"
    r = refine(cqr)
    @test r isa CompactQuadratureRule{Triangle,BigFloat} && hasWeights(r)
    @test quadratureAccuracy(expand(r)) < big"1e-70"
    @test maximum(abs.(orbitParameters(r) .- orbitParameters(cqr))) < big"1e-9"

    # tetrahedron: checks the integral constants of the tetrahedron basis
    cqr = positional_rule(Tetrahedron(), 5, [0,2,1,0],
      BigFloat[big"3.108859193e-01", big"9.273525031e-02", big"4.550370413e-02"])
    r = refine(cqr)
    @test quadratureAccuracy(expand(r)) < big"1e-70"
    @test abs(sum(expand(r).weights) - big(4)/3) < big"1e-70"

    # general points
    cqr = conical_rule(BigFloat)
    @test quadratureAccuracy(expand(cqr)) < big"1e-70"
    cqr = CompactQuadratureRule(cqr.domain, cqr.degree,
      [OrbitBlock(b.kind, round.(b.params; digits=10), round(b.weight; digits=10)) for b in eachorbit(cqr)])
    @test quadratureAccuracy(expand(cqr)) > big"1e-12"
    r = refine(cqr)
    @test quadratureAccuracy(expand(r)) < big"1e-60"
    @test maximum(maximum(abs, p - q) for (p, q) in zip(expand(r).points, expand(cqr).points)) < big"1e-8"
  end
end

@testset "isFullySymmetric" begin
  # S21 orbit: invariant under all permutations of the vertices
  sym = expand(positional_rule(tri, 2, [0,1,0], [1/6]))
  @test isFullySymmetric(sym)
  # A3 orbit (rotations only) is not invariant under reflections
  rot = expand(positional_rule(tri, 1, [0,0,0,1,0,0,0,0], [0.2, 0.3], [1/3]))
  @test !isFullySymmetric(rot)
  # tetrahedron and cubes
  @test isFullySymmetric(expand(positional_rule(Tetrahedron(), 2, [0,1,0,0,0], [0.1381966011250105])))
  @test isFullySymmetric(expand(positional_rule(Quadrilateral(), 3, [0,0,1,0], [1/sqrt(3)])))
  @test isnothing(isFullySymmetric(expand(positional_rule(Prism(), 1, [1,0,0,0,0,0], Float64[]))))
end

@testset "Compact rule from orbits" begin
  s3, s21 = orbitKind(tri, :s3), orbitKind(tri, :s21)
  orbits = [OrbitBlock(s21, (0.470142064105115,), 0.132394152788506), OrbitBlock(s3, (), 0.225),
            OrbitBlock(s21, (0.101286507323456,), 0.125939180544827)]
  cqr = CompactQuadratureRule(tri, 5, orbits)
  @test eachorbit(cqr) == orbits
  @test orbitParameters(cqr) == [0.470142064105115, 0.101286507323456]
  @test orbitWeights(cqr) == [0.132394152788506, 0.225, 0.125939180544827]
  @test sprint(show, orbits[2]) == "OrbitBlock(:s3, (), 0.225)"

  # the points are in the order of the orbits
  qr = expand(cqr)
  @test length(qr) == 7
  @test qr.points[4] ≈ [-1/3, -1/3]
  test_quadrature_rule(qr)

  # expand and compact are inverse to each other, up to the order of the orbits. This also
  # holds for a rule on another reference element.
  sorted = CompactQuadratureRule(tri, 5, orbits[[2, 1, 3]])
  moved = transform(qr, ReferenceElement(Triangle, [[0.0, 0.0], [1.0, 0.0], [0.0, 1.0]], [[1,2], [1,3], [2,3]], 0.5))
  for rule in (qr, moved)
    cqr2 = compact(rule)
    @test [b.kind for b in eachorbit(cqr2)] == [s3, s21, s21]
    @test orbitParameters(cqr2) ≈ orbitParameters(sorted)
    @test orbitWeights(cqr2) ≈ orbitWeights(sorted)
  end

  # number types
  @test CompactQuadratureRule(BigFloat, cqr) isa CompactQuadratureRule{Triangle,BigFloat}
  @test orbitParameters(CompactQuadratureRule(BigFloat, cqr)) == orbitParameters(cqr)
  @test OrbitBlock(s21, (1//5,), 0.5f0) isa OrbitBlock{typeof(s21),Float32}

  # invalid input
  @test_throws DimensionMismatch OrbitBlock(s21, (0.1, 0.2))
  @test_throws ArgumentError CompactQuadratureRule(tri, 1, [OrbitBlock(s3, (), 1.0), OrbitBlock(s21, (0.1,))])
  @test_throws ArgumentError CompactQuadratureRule(tri, 1, [OrbitBlock(orbitKind(Tetrahedron(), :s4), (), 1.0)])
end
