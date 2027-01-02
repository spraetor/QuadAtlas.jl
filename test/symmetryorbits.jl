# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using StaticArrays: SVector
using Random: Random, shuffle
using QuadAtlas: checkStrictlyInside
using QuadAtlas: legacyOrbitKinds, catalogName, region

const all_domains = (Point(), Line(), Triangle(), Quadrilateral(), Tetrahedron(), Hexahedron(), Prism(), Pyramid())

# The names, their order and the numbers of parameters and points are part of the file
# format: do not change this table, but introduce a new catalog.
@testset "Orbit catalog FEQR-v1" begin
  catalog = Dict(
    Point() => [(:zero0, 0, 1)],
    Line() => [(:zero1, 0, 1), (:symm_r, 1, 2), (:plain, 1, 1)],
    Triangle() => [(:s3, 0, 1), (:s21, 1, 3), (:s111, 2, 6), (:a3, 2, 3), (:m12, 2, 2),
      (:m13, 2, 2), (:m23, 2, 2), (:plain, 2, 1)],
    Quadrilateral() => [(:zero2, 0, 1), (:d4_a0, 1, 4), (:d4_aa, 1, 4), (:d4_ab, 2, 8), (:plain, 2, 1)],
    Tetrahedron() => [(:s4, 0, 1), (:s31, 1, 4), (:s22, 1, 6), (:s211, 2, 12), (:s1111, 3, 24), (:plain, 3, 1)],
    Hexahedron() => [(:zero3, 0, 1), (:symm_r00, 1, 6), (:symm_rrr, 1, 8), (:symm_rr0, 1, 12),
      (:symm_rs0, 2, 24), (:symm_rrs, 2, 24), (:symm_rst, 3, 48), (:plain, 3, 1)],
    Prism() => [(:s3, 0, 1), (:s3_pm, 1, 2), (:s21, 1, 3), (:s21_pm, 2, 6), (:s111, 2, 6), (:s111_pm, 3, 12), (:plain, 3, 1)],
    Pyramid() => [(:zero2_z, 1, 1), (:d4_a0_z, 2, 4), (:d4_aa_z, 2, 4), (:d4_ab_z, 3, 8), (:plain, 3, 1)],
  )
  legacy = Dict(Point() => 1, Line() => 2, Triangle() => 8, Quadrilateral() => 4,
    Tetrahedron() => 5, Hexahedron() => 8, Prism() => 6, Pyramid() => 4)
  for Ω in all_domains
    @test catalogName(Ω) == "FEQR-v1"
    kinds = orbitCatalog(Ω)
    @test [(orbitName(k), nparams(k), multiplicity(k)) for k in kinds] == catalog[Ω]
    @test allunique(orbitName.(kinds))
    @test all(k -> orbitKind(Ω, orbitName(k)) === k, kinds)
    @test legacyOrbitKinds(Ω) === kinds[1:legacy[Ω]]
    @test nparams(last(kinds)) == dimension(Ω)
  end
  @test_throws ArgumentError orbitKind(Triangle(), :s4)
  @test_throws DimensionMismatch expand(orbitKind(Triangle(), :s21), [0.1, 0.2])
  @test sprint(show, orbitKind(Triangle(), :s21)) == "OrbitKind(Triangle, :s21)"
end

@testset "Triangle symmetry orbits" begin
  orbits = orbitCatalog(Triangle())

  @test orbitName.(orbits) == (:s3, :s21, :s111, :a3, :m12, :m13, :m23, :plain)
  @test nparams.(orbits) == (0, 1, 2, 2, 2, 2, 2, 2)
  @test multiplicity.(orbits) == (1, 3, 6, 3, 2, 2, 2, 1)

  p = SVector(0.2, 0.3)
  c = 1.0 - sum(p)

  @test expand(orbits[5], p) == SVector(
    SVector(0.2, 0.3, c),
    SVector(0.3, 0.2, c),
  )
  @test expand(orbits[6], p) == SVector(
    SVector(0.2, 0.3, c),
    SVector(c, 0.3, 0.2),
  )
  @test expand(orbits[7], p) == SVector(
    SVector(0.2, 0.3, c),
    SVector(0.2, c, 0.3),
  )
end

# names and all parameters of the orbits
_names(orbits) = [orbitName(b.kind) for b in orbits]
_params(orbits) = [p for b in orbits for p in b.params]

@testset "Orbit detection" begin
  domain = Triangle()
  points = [
    SVector(0.1, 0.2, 0.7),
    SVector(0.1, 0.7, 0.2),
    SVector(0.4, 0.3, 0.3),
  ]
  weights = [0.125, 0.125, 0.2]

  detected = detectSymmetryOrbits(domain, points;
    weights=weights,
    kinds=(orbitKind(domain, :m23), orbitKind(domain, :plain)))

  @test _names(detected) == [:m23, :plain]
  @test _params(detected) ≈ [0.1, 0.2, 0.4, 0.3]
  @test [b.weight for b in detected] == [0.125, 0.2]

  asymmetric = detectSymmetryOrbits(domain, points;
    kinds=(orbitKind(domain, :plain),))
  @test _names(asymmetric) == [:plain, :plain, :plain]
  @test all(b -> isnothing(b.weight), asymmetric)
  @test_throws ArgumentError detectSymmetryOrbits(domain, points; kinds=(orbitKind(domain, :s21),))
  @test_throws DimensionMismatch detectSymmetryOrbits(domain, points; weights=[1.0])
  @test isempty(detectSymmetryOrbits(domain, []))
  @test isempty(detectSymmetryOrbits(domain, []; weights=[]))
  @test_throws DimensionMismatch detectSymmetryOrbits(domain, []; weights=[1.0])

  # points of one orbit with different weights are not an orbit of the weighted rule
  s21 = collect(expand(orbitKind(domain, :s21), [0.2]))
  @test _names(detectSymmetryOrbits(domain, s21)) == [:s21]
  @test _names(detectSymmetryOrbits(domain, s21; weights=[1.0, 1.0, 1.0 + 1e-6])) == [:m23, :plain]

  # nearly symmetric points: depends on the tolerance
  near = [s21[1], s21[2], s21[3] + SVector(1e-9, -1e-9, 0)]
  @test :s21 ∉ _names(detectSymmetryOrbits(domain, near))
  @test _names(detectSymmetryOrbits(domain, near; point_tol=1e-8)) == [:s21]
end

@testset "Hexahedron identity orbit" begin
  orbits = orbitCatalog(Hexahedron())

  @test nparams.(orbits) == (0, 1, 1, 1, 2, 2, 3, 3)
  @test multiplicity.(orbits) == (1, 6, 8, 12, 24, 24, 48, 1)

  p = SVector(0.2, -0.3, 0.4)
  @test expand(orbits[8], p) == [SVector(0.2, -0.3, 0.4)]
  @test compact(orbits[8], p) == (0.2, -0.3, 0.4)
end

# Random, distinct orbit parameters for which all orbit points lie inside the domain
# and the orbit is not degenerate.
function _orbit_params(rng, ::Type{T}, Ω, kind) where {T}
  n = nparams(kind)
  r = sort(T(1)/20 .+ T(3)/20 .* rand(rng, T, n))        # barycentric values in (0.05, 0.2)
  if Ω isa Union{Line,Quadrilateral,Hexahedron}
    r = T(1)/10 .+ T(8)/10 .* rand(rng, T, n)            # Cartesian values in (0.1, 0.9)
  elseif Ω isa Prism && orbitName(kind) in (:s3_pm, :s21_pm, :s111_pm, :plain)
    r[end] = T(1)/10 + T(8)/10 * rand(rng, T)            # axial coordinate
  elseif Ω isa Pyramid
    r[end] = -T(1)/2 + T(6)/10 * rand(rng, T)            # height in (-0.5, 0.1)
  end
  return r
end

@testset "Orbit points ($T)" for T in (Float32, Float64, BigFloat)
  rng = Random.MersenneTwister(1)
  for Ω in all_domains, kind in orbitCatalog(Ω)
    params = _orbit_params(rng, T, Ω, kind)
    points = @inferred expand(kind, params)
    @test length(points) == multiplicity(kind)
    @test eltype(eltype(points)) == T
    @test all(maximum(abs, points[i] - points[j]) > sqrt(eps(T)) for i in eachindex(points) for j in 1:i-1)
    Ω isa Point && continue
    @test all(x -> checkStrictlyInside(ReferenceElement(Ω), cartesianCoordinates(Ω, x)), points)
  end
end

_sameset(A, B, tol) = length(A) == length(B) &&
  all(any(maximum(abs, a - b) <= tol for b in B) for a in A)

@testset "compact ∘ expand round trip ($T)" for T in (Float32, Float64, BigFloat)
  rng = Random.MersenneTwister(42)
  tol = 100 * eps(T)
  dist(a, b) = maximum(abs.(a .- b); init=zero(T))
  for Ω in all_domains
    for kind in orbitCatalog(Ω), _ in 1:5
      points = collect(expand(kind, _orbit_params(rng, T, Ω, kind)))
      params = compact(kind, points[1])
      @test params isa NTuple{nparams(kind),T}
      # the parameters reproduce the whole orbit, and are the same for all of its points
      @test _sameset(collect(expand(T, kind, params)), points, tol)
      @test all(x -> dist(compact(kind, x), params) <= tol, points)
      # they do not depend on rounding errors, not even where a coordinate is zero
      noise = 1000 * eps(T)
      for x in points
        y = x + noise * (2 * rand(rng, typeof(x)) .- 1)
        q = compact(kind, y)
        @test !isnothing(q) && dist(q, params) <= 4 * noise
      end
    end
  end
end

@testset "Points that are not in an orbit" begin
  # a general point, without any symmetry, is only in the orbits without a condition
  general = Dict(Line() => [0.3], Triangle() => [0.2, 0.3, 0.5], Quadrilateral() => [0.3, -0.6],
    Tetrahedron() => [0.1, 0.17, 0.3, 0.43], Hexahedron() => [0.3, -0.6, 0.8],
    Prism() => [0.2, 0.3, 0.5, 0.4], Pyramid() => [0.3, -0.1, 0.2])
  accepted = Dict(Line() => [:symm_r, :plain], Triangle() => [:s111, :a3, :m12, :m13, :m23, :plain],
    Quadrilateral() => [:d4_ab, :plain], Tetrahedron() => [:s1111, :plain], Hexahedron() => [:symm_rst, :plain],
    Prism() => [:s111_pm, :plain], Pyramid() => [:d4_ab_z, :plain])
  for (Ω, x) in general
    @test [orbitName(k) for k in orbitCatalog(Ω) if !isnothing(compact(k, x))] == accepted[Ω]
  end

  kind = orbitKind(Triangle(), :s21)
  @test isnothing(compact(kind, [0.2, 0.2 + 1e-6, 0.6 - 1e-6]))
  @test compact(kind, [0.2, 0.2 + 1e-6, 0.6 - 1e-6]; atol=1e-5)[1] ≈ 0.2 + 5e-7
  # a coordinate that is zero up to rounding errors
  @test compact(orbitKind(Pyramid(), :d4_a0_z), [1e-17, 0.5, 0.2]) == (0.5, 0.2)
  @test compact(orbitKind(Quadrilateral(), :d4_a0), [1e-17, -0.5]) == (0.5,)
  @test compact(orbitKind(Triangle(), :s3), [1//3, 1//3, 1//3]) == ()
end

@testset "Orbit detection with arbitrary point order" begin
  rng = Random.MersenneTwister(7)
  points = shuffle(rng, collect(expand(orbitKind(Hexahedron(), :symm_rs0), [0.3, 0.7])))   # orbit (a,b,0)
  detected = detectSymmetryOrbits(Hexahedron(), points)
  @test _names(detected) == [:symm_rs0]
  @test _params(detected) ≈ [0.3, 0.7]

  points = shuffle(rng, collect(expand(orbitKind(Tetrahedron(), :s211), [0.1, 0.2])))   # orbit S211
  detected = detectSymmetryOrbits(Tetrahedron(), points)
  @test _names(detected) == [:s211]
end

@testset "Orbits in rule files of version 1" begin
  rule(T, Ω, orbits, positions) = CompactQuadratureRule(T, Dict("dim" => dimension(Ω), "region" => region(Ω),
    "degree" => 0, "orbits" => orbits, "positions" => positions))
  # general points of a triangle are stored by three numbers whose sum is not exactly one:
  # reading must not move the point
  p = parse.(BigFloat, ["0.2001", "0.3", "0.5"])
  block = only(eachorbit(rule(BigFloat, Triangle(), [0,0,0,0,0,0,0,1], string.(p))))
  @test block.kind == orbitKind(Triangle(), :plain)
  x = cartesianCoordinates(Triangle(), only(expand(block)))
  @test x ≈ [-p[1]+p[2]-p[3], -p[1]-p[2]+p[3]] rtol=1e-70
  @test_throws ArgumentError rule(Float64, Tetrahedron(), [0,0,0,0,0,1], ["0.1","0.2","0.3"])
  @test_throws DimensionMismatch rule(Float64, Triangle(), [0,1], ["0.1","0.2"])

  # shorter lists of orbits
  @test eachorbit(rule(Float64, Triangle(), [1,1], ["0.1"])) ==
    [OrbitBlock(orbitKind(Triangle(), :s3), Float64[]), OrbitBlock(orbitKind(Triangle(), :s21), [0.1])]
end
