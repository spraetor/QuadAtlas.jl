# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas: orbitCoordinateType, orbitCoordinates

using Random: Random
using StaticArrays: SVector

@testset "Orbit coordinates" begin
  # known points, including a sum of the coordinates that is not one
  @test cartesianCoordinates(Triangle(), [0.4, 0.2, 0.4]) ≈ [-0.6, -0.2]
  @test cartesianCoordinates(Triangle(), [0.5, 0.3, 0.3]) ≈ [-0.5, -0.5]
  @test cartesianCoordinates(Tetrahedron(), [0.35, 0.15, 0.25, 0.25]) ≈ [-0.7, -0.5, -0.5]
  @test cartesianCoordinates(Prism(), [1/2, 1/4, 1/4, -0.5]) ≈ [-1/2, -1/2, -0.5]
  @test cartesianCoordinates(Line(), [-0.4]) == [-0.4]
  @test cartesianCoordinates(Pyramid(), [0.1, 0.2, 0.3]) == [0.1, 0.2, 0.3]
  @test orbitCoordinates(Hexahedron(), [0.1, 0.2, 0.3]) == [0.1, 0.2, 0.3]
  @test_throws DimensionMismatch cartesianCoordinates(Triangle(), [0.5, 0.5])
  @test_throws DimensionMismatch orbitCoordinates(Quadrilateral(), [0.1, 0.2, 0.3])

  # vertices of the simplices
  for Ω in (Point(), Triangle(), Tetrahedron()), i in 1:vertices(Ω)
    e = [Float64(i == j) for j in 1:vertices(Ω)]
    @test cartesianCoordinates(Ω, e) == coordinates(ReferenceElement(Ω), i)
    @test orbitCoordinates(Ω, Float64.(coordinates(ReferenceElement(Ω), i))) == e
  end
end

@testset "Orbit coordinates round trip ($T)" for T in (Float64, BigFloat)
  rng = Random.MersenneTwister(1)
  tol = 100 * eps(T)
  for Ω in (Point(), Line(), Triangle(), Quadrilateral(), Tetrahedron(), Hexahedron(), Prism(), Pyramid())
    ref = ReferenceElement(Ω)
    d = dimension(Ω)
    points = [SVector{d,T}(x) for x in coordinates(ref)]
    if d > 0
      append!(points, [sum(SVector{d,T}(coordinates(ref, i)) for i in f) / length(f) for f in ref.facets])
      append!(points, [2 * rand(rng, SVector{d,T}) .- 1 for _ in 1:10])
    end
    for x in points
      ξ = @inferred orbitCoordinates(Ω, x)
      @test ξ isa orbitCoordinateType(T, Ω)
      y = @inferred cartesianCoordinates(Ω, ξ)
      @test y isa SVector{d,T}
      @test all(abs.(y - x) .<= tol)
      # the explicit formulas agree with the linear solve for a general reference element
      if Ω isa Union{AbstractSimplex,Prism}
        @test maximum(abs, ξ - barycentricCoordinates(ref, x)) <= tol
      end
    end
    # the points of the orbits have this type
    for kind in orbitCatalog(Ω)
      @test eltype(expand(kind, T[T(i)/10 for i in 1:nparams(kind)])) == orbitCoordinateType(T, Ω)
    end
  end
end
