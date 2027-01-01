# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using LinearAlgebra: det, norm
using StaticArrays: SVector, @SMatrix
const FRAME_DOMAINS = Tuple(Ω() for Ω in Base.uniontypes(QuadAtlas.AllDomains))

# The image of the canonical reference element under x ↦ A*x + b.
function affine_frame(Ω, A, b)
  ref = ReferenceElement(Ω)
  d = dimension(Ω)
  corners = [SVector{d}(A*x + b) for x in coordinates(ref)]
  return ReferenceElement(typeof(Ω), corners, facets(ref), abs(det(A)) * volume(ref))
end

# Rational coefficients, so that the images are exact: the unit element of DUNE (not for the
# pyramid), and a rotated, sheared, reflected and far away element.
function test_frames(Ω)
  d = dimension(Ω)
  shear = (@SMatrix [1//2 -1//4 0; 3//4 1 1//8; 0 1//2 2])[1:d,1:d]
  reflection = [i == j ? (i == 1 ? -1//1 : 1//1) : 0//1 for i in 1:d, j in 1:d]
  scaling = [i == j ? 1//2 : 0//1 for i in 1:d, j in 1:d]
  frames = [affine_frame(Ω, scaling, fill(1//2, d)), affine_frame(Ω, shear, (1:d) .// 1),
            affine_frame(Ω, reflection, zeros(Int, d)), affine_frame(Ω, scaling, fill(10^6//1, d))]
  Ω == Pyramid() && push!(frames, ReferenceElement(Pyramid, SVector{3,Rational{Int}}[[0,0,0], [1,0,0], [0,1,0], [1,1,0], [0,0,1]],
    [[1,2,3,4], [1,3,5], [2,4,5], [1,2,5], [3,4,5]], 1//3))
  return frames
end

# A rule of moderate degree on every domain.
function frame_rule(T, name)
  name == "line" && return expand(CompactQuadratureRule(Line(), 5,
    [OrbitBlock(orbitKind(Line(), :zero1), (), T(4)/9), OrbitBlock(orbitKind(Line(), :symm_r), (sqrt(T(3)/5),), T(5)/18)]))
  return expand(last(readRule(T, joinpath(@__DIR__, "..", "rules", "compact", "WV15", name * ".yml"))))
end
const FRAME_RULES = ("line", "triangle/5-7", "quadrilateral/5-8", "tetrahedron/5-14", "hexahedron/5-14", "prism/5-16", "pyramid/5-15")

@testset "Frame maps ($(nameof(typeof(Ω))), $T)" for Ω in FRAME_DOMAINS, T in (Float64, BigFloat)
  ref = ReferenceElement(Ω)
  frames = dimension(Ω) == 0 ? [ref] : [ref; test_frames(Ω)]
  for refIn in frames, refOut in frames
    F = frameMap(T, refIn, refOut)
    size = maximum(norm(x) for x in coordinates(refOut)) + 1
    for (x, y) in zip(coordinates(refIn), coordinates(refOut))
      @test norm(F(x) - y) <= 100 * eps(T) * size
      @test F(x) isa SVector{dimension(Ω),T}
    end
    @test volumeFactor(F) ≈ volume(refOut) / volume(refIn)
  end
end

@testset "Frame maps: invalid reference elements" begin
  ref = ReferenceElement(Quadrilateral())
  quad(corners, volume; facets=facets(ref)) = ReferenceElement(Quadrilateral, SVector{2,Float64}.(corners), facets, volume)

  unit = quad([[0,0], [1,0], [0,1], [1,1]], 1.0)
  @test frameMap(ref, unit)([0.0, 0.0]) == [0.5, 0.5]
  # vertices on a line, not a parallelogram, wrong volume, other facets, other domain
  @test_throws ArgumentError frameMap(ref, quad([[0,0], [1,1], [2,2], [3,3]], 1.0))
  @test_throws ArgumentError frameMap(quad([[0,0], [1,1], [2,2], [3,3]], 1.0), ref)
  @test_throws ArgumentError frameMap(ref, quad([[0,0], [1,0], [0,1], [2,2]], 2.0))
  @test_throws ArgumentError frameMap(ref, quad([[0,0], [1,0], [0,1], [1,1]], 2.0))
  @test_throws ArgumentError frameMap(ref, quad([[0,0], [1,0], [0,1], [1,1]], 1.0; facets=[[1,2], [2,3], [3,4], [4,1]]))
  @test_throws ArgumentError frameMap(ref, ReferenceElement(Triangle()))
  # only the corners are given
  @test_throws ArgumentError ReferenceElement(Quadrilateral(), [[0,0], [1,0], [0,1], [1,2]])
  @test_throws ArgumentError ReferenceElement(Triangle(), [[0,0], [1,0], [2,0]])
  @test_throws DimensionMismatch ReferenceElement(Triangle(), [[0,0], [1,0]])
  @test_throws DimensionMismatch ReferenceElement(Triangle(), [[0,0,0], [1,0,0], [0,1,0]])
  @test_throws DimensionMismatch AffineMap(Float64, ref, [[0,0], [1,0], [0,1]])

  # the same error in both elements
  for wrong in (ReferenceElement(Line, [[-1.0], [1.0]], [[1], [2]], 3.0), quad([[0,0], [1,0], [0,1], [1,1]], 2.0),
                quad([[0,0], [1,0], [0,1], [1,1]], 1.0; facets=[[1,2], [2,3], [3,4], [4,1]]))
    @test_throws ArgumentError frameMap(wrong, wrong)
    @test_throws ArgumentError QuadratureRule(wrong, 0, [fill(0.5, dimension(wrong))], [Float64(volume(wrong))])
  end

  # not a reference element at all
  line(vertices, facets, volume) = ReferenceElement(Line, vertices, facets, volume)
  @test_throws DimensionMismatch line([[-1.0]], [[1], [2]], 2.0)
  @test_throws DimensionMismatch line([[-1.0], [1.0], [2.0]], [[1], [2]], 2.0)
  @test_throws DimensionMismatch line([[-1.0, 0.0], [1.0, 0.0]], [[1], [2]], 2.0)
  @test_throws DimensionMismatch line([[-1.0], [1.0]], [[1]], 2.0)
  @test_throws ArgumentError line([[-1.0], [1.0]], [[1], [3]], 2.0)
  @test_throws ArgumentError line([[-1.0], [1.0]], [[1], Int[]], 2.0)
  @test_throws ArgumentError line([[-1.0], [1.0]], [[1, 1], [2]], 2.0)
  @test_throws ArgumentError line([[-1.0], [NaN]], [[1], [2]], 2.0)
  @test_throws ArgumentError line([[-1.0], [1.0]], [[1], [2]], Inf)
  @test_throws ArgumentError line([[-1.0], [1.0]], [[1], [2]], 0.0)

  # the image can have a higher dimension
  F = AffineMap(Float64, ref, [SVector(0.0,0.0,0.0), SVector(1.0,0.0,1.0), SVector(0.0,1.0,0.0), SVector(1.0,1.0,1.0)])
  @test F([0, 0]) ≈ [0.5, 0.5, 0.5]
  @test 4 * volumeFactor(F) ≈ sqrt(2)
end

@testset "Number types with low precision ($T)" for T in (Float16, Float32)
  for Ω in FRAME_DOMAINS
    ref, dune = ReferenceElement(Ω), duneReferenceElement(Ω)
    for element in (ref, dune)
      made = ReferenceElement(Ω, coordinates(element))
      @test volume(made) == volume(element) && facets(made) == facets(element) && coordinates(made) == coordinates(element)
      made = ReferenceElement(Ω, [Float64.(x) for x in coordinates(element)])
      @test volume(made) ≈ volume(element) && (Ω == Point() || volume(made) isa Float64)
    end
    center = SVector{dimension(Ω),T}(sum(coordinates(ref)) / length(coordinates(ref)))
    qr = QuadratureRule(Ω, 0, [center], [T(volume(ref))])
    qr1 = transform(qr, dune)
    @test eltype(qr1.weights) == T && testWeights(qr1; tol=8 * eps(T)) && norm(only(canonical(qr1).points) - center) <= 8 * eps(T)
    dimension(Ω) == 0 && continue
    @test isPI(qr1)
    @test_throws ArgumentError frameMap(T, ref, ReferenceElement(typeof(Ω), coordinates(dune), facets(dune), 1.1 * volume(dune)))
  end
end

@testset "Same reference element" begin
  same_frame = QuadAtlas._same_frame
  for Ω in FRAME_DOMAINS, T in (Float32, Float64, BigFloat)
    ref = ReferenceElement(Ω)
    # volumes like 4/3 are rounded in the conversion
    copied = ReferenceElement{typeof(Ω),T,SVector{dimension(Ω),T}}(ref)
    @test same_frame(T, ref, copied) && same_frame(T, copied, ref)
    @test dimension(Ω) == 0 || !same_frame(T, ref, first(test_frames(Ω)))
  end
  line = ReferenceElement(Line())
  @test !same_frame(Float64, line, ReferenceElement(Line, coordinates(line), facets(line), 1))
end

@testset "Transform a rule ($name)" for name in FRAME_RULES
  T = BigFloat
  qr = frame_rule(T, name)
  Ω = domain(qr)
  @test transform(qr, ReferenceElement(Ω)) === qr
  frames = test_frames(Ω)
  for ref in frames
    qr1 = transform(qr, ref)
    @test qr1.degree == qr.degree && getProperties(qr1) == getProperties(qr)
    # the sum of the weights is only as accurate as the numbers in the file
    @test sum(qr1.weights) / volume(qr1.ref) ≈ sum(qr.weights) / volume(qr.ref) rtol=1e-60
    @test testWeights(qr1; tol=big"1e-28")
    # moments of degree one: the integral of x is the volume times the center
    center = sum(coordinates(qr1.ref)) / length(coordinates(qr1.ref))
    Ω == Pyramid() || @test norm(integrate(identity, qr1) / volume(qr1.ref) - center) < 1e-28 * (1 + norm(center))
    # to the canonical element and to another element
    for (qr2, qr3) in ((canonical(qr1), qr), (transform(qr1, last(frames)), transform(qr, last(frames))))
      @test all(norm(x - y) < 1e-60 for (x, y) in zip(qr2.points, qr3.points))
      @test qr2.weights ≈ qr3.weights rtol=1e-60
    end
    @test quadratureAccuracy(qr1) < 1e-28
  end
end

@testset "Transform between a unit square and the canonical square" begin
  ref = ReferenceElement(Quadrilateral())
  unit = ReferenceElement(Quadrilateral, SVector{2,Float64}[[0,0], [1,0], [0,1], [1,1]], facets(ref), 1.0)
  qr = QuadratureRule(unit, 1, [SVector(0.5, 0.5)], [1.0])
  for qr1 in (transform(qr, ref), canonical(qr))
    @test qr1.points == [[0.0, 0.0]] && qr1.weights == [4.0]
  end
  wrong = ReferenceElement(Quadrilateral, SVector{2,Float64}[[0,0], [1,0], [0,1], [1,1]], facets(ref), 2.0)
  @test_throws ArgumentError transform(qr, wrong)
  @test_throws ArgumentError transform(qr, ReferenceElement(Triangle()))
end

@testset "Rules on other reference elements ($name)" for name in FRAME_RULES
  T = BigFloat
  cqr = compact(frame_rule(T, name))
  qr = expand(cqr)
  Ω = domain(qr)
  for ref in test_frames(Ω)
    qr1 = expand(cqr, ref)
    @test qr1.points == transform(qr, ref).points && qr1.weights == transform(qr, ref).weights
    qr2 = expand(withoutWeights(cqr), ref)
    @test qr2.weights ≈ qr1.weights rtol=1e-25

    # the weights are determined by the points
    @test getWeights(ref, 0, [sum(coordinates(qr1.ref)) / length(coordinates(qr1.ref))]) ≈ [volume(ref)] rtol=1e-60
    if length(qr) <= 8
      @test getWeights(ref, qr.degree, qr1.points) ≈ qr1.weights rtol=1e-25
      @test QuadratureRule(ref, qr.degree, qr1.points).weights ≈ qr1.weights rtol=1e-25
    end

    # properties and symmetry do not depend on the reference element
    @test getProperties(qr1) == getProperties(qr)
    @test isFullySymmetric(qr1) === isFullySymmetric(qr)

    # only reference elements with a name can be written to a file
    if coordinates(ref) in (coordinates(ReferenceElement(Ω)), coordinates(duneReferenceElement(Ω)))
      @test RuleRecord(qr1; reference="TEST", digits=60).accuracy < 1e-28
    else
      @test_throws ArgumentError RuleRecord(qr1; reference="TEST", digits=60)
    end
  end
end

@testset "Points inside of other reference elements" begin
  checkInside, checkStrictlyInside = QuadAtlas.checkInside, QuadAtlas.checkStrictlyInside
  for Ω in FRAME_DOMAINS, ref in (dimension(Ω) == 0 ? [] : test_frames(Ω))
    canonical_ref = ReferenceElement(Ω)
    F = frameMap(Float64, canonical_ref, ref)
    center = sum(coordinates(ref)) / length(coordinates(ref))
    @test checkInside(ref, center) && checkStrictlyInside(ref, center)
    tol = 1e-9
    for x in coordinates(ref)
      y = Float64.(x)
      # the vertices are on the boundary, and points between them and the center are inside
      @test checkInside(ref, y, tol) && !checkStrictlyInside(ref, y, tol)
      @test checkStrictlyInside(ref, y + (center - y) / 100, tol)
      @test !checkInside(ref, y - (center - y) / 100, tol)
    end
    # between the bounding box and the element
    if Ω == Pyramid()
      @test checkInside(canonical_ref, [0.3, 0.0, 0.3]) && checkInside(ref, F([0.3, 0.0, 0.3]))
      @test !checkInside(canonical_ref, [0.4, 0.0, 0.3]) && !checkInside(ref, F([0.4, 0.0, 0.3]))
    end
  end

  # barycentric coordinates in a prism whose axis is not vertical
  ref = test_frames(Prism())[2]
  F = frameMap(Float64, ReferenceElement(Prism()), ref)
  x = [0.2, -0.5, 0.3]
  @test barycentricCoordinates(ref, F(x)) ≈ barycentricCoordinates(Prism(), x)
end

@testset "Geometry maps on other reference elements ($(nameof(typeof(Ω))))" for Ω in FRAME_DOMAINS
  dimension(Ω) == 0 && continue
  d = dimension(Ω)
  canonical_ref = ReferenceElement(Ω)
  center = SVector{d,Float64}(sum(coordinates(canonical_ref)) / length(coordinates(canonical_ref)))
  # an embedded element, for cubes, prisms and pyramids not affine
  corners = [SVector{d+1,Float64}([x .+ 0.2 .* prod(x); sum(x)]) for x in coordinates(canonical_ref)]
  reference_geo = MultiLinearGeometry(canonical_ref, corners)
  for ref in test_frames(Ω)
    geo = MultiLinearGeometry(ref, corners)
    F = frameMap(Float64, canonical_ref, ref)
    for (x, y) in zip(coordinates(ref), corners)
      @test geo(Float64.(x)) ≈ y atol=1e-9
    end
    @test geo(F(center)) ≈ reference_geo(center) atol=1e-9
    @test domain(geo) == Ω
  end
  @test_throws DimensionMismatch MultiLinearGeometry(canonical_ref, corners[1:end-1])

  # an affine element
  affine = [SVector{d+1,Float64}([2 .* x; sum(x)]) for x in coordinates(canonical_ref)]
  geo1, geo2 = AffineGeometry(canonical_ref, affine), MultiLinearGeometry(canonical_ref, affine)
  @test geo1(center) ≈ geo2(center)
  Ω isa Union{Line,Triangle,Tetrahedron} || @test_throws ArgumentError AffineGeometry(canonical_ref, corners)
end
