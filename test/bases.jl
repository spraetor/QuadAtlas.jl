# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas: degree, evaluate, evaluate!, gradient, gradient!, moments
using QuadAtlas: JacobiPolySet
using LinearAlgebra: Diagonal, I, norm
using StaticArrays: SVector
isdefined(@__MODULE__, :NoGradient) || include("nogradient.jl")

const BASIS_DOMAINS = (Point(), Line(), Triangle(), Quadrilateral(), Tetrahedron(), Hexahedron(), Prism(), Pyramid())

# The Gauss-Legendre rule with n points, computed by Newton's method.
function gauss_legendre(T, n)
  function legendre(x)   # P_n(x) and its derivative
    p0, p1 = one(x), x
    for k in 1:n-1
      p0, p1 = p1, ((2k+1)*x*p1 - k*p0)/(k+1)
    end
    return p1, n*(x*p1 - p0)/(x^2 - 1)
  end
  xs = [cos(T(π)*(4k-1)/(4n+2)) for k in 1:n]
  for _ in 1:10
    xs = [x - /(legendre(x)...) for x in xs]
  end
  return xs, [2/((1-x^2)*legendre(x)[2]^2) for x in xs]
end

# An independent rule on every domain: the Gauss rule on a cube, mapped to the domain by collapsed
# coordinates. Returns the point and the factor of the weight.
from_cube(::Union{Line,Quadrilateral,Hexahedron}, a...) = SVector(a), one(a[1])
from_cube(::Triangle, a, b) = SVector((1+a)*(1-b)/2 - 1, b), (1-b)/2
from_cube(::Prism, a, b, c) = SVector((1+a)*(1-b)/2 - 1, b, c), (1-b)/2
from_cube(::Tetrahedron, a, b, c) = SVector((1+a)*(1-b)*(1-c)/4 - 1, (1+b)*(1-c)/2 - 1, c), (1-b)*(1-c)^2/8
from_cube(::Pyramid, a, b, c) = SVector(a*(1-c)/2, b*(1-c)/2, c), (1-c)^2/4

function collapsed_gauss(T, Ω, n)
  xs, ws = gauss_legendre(T, n)
  points, weights = SVector{dimension(Ω),T}[], T[]
  for i in Iterators.product(ntuple(_ -> 1:n, dimension(Ω))...)
    x, factor = from_cube(Ω, xs[collect(i)]...)
    push!(points, x); push!(weights, factor * prod(ws[collect(i)]))
  end
  return points, weights
end

@testset "Orthonormal basis ($(nameof(typeof(Ω))), $T)" for Ω in BASIS_DOMAINS[2:end], (T, p) in ((Float64, 8), (BigFloat, 4))
  basis = ModalPolySet(T, Ω, p)
  d = dimension(Ω)
  @test domain(basis) == Ω && degree(basis) == p && ctype(basis) == T
  @test length(basis) == binomial(p+d, d)

  # exact up to degree 2p, including the factor from the collapsed coordinates
  points, weights = collapsed_gauss(T, Ω, p+2)
  tol = 1000*eps(T)
  @test sum(weights) ≈ volume(ReferenceElement(Ω)) atol=tol
  V = evaluate(basis, points)
  @test eltype(V) == T
  @test norm(V * Diagonal(weights) * V' - I, Inf) < tol
  b = V * weights
  @test norm(b - moments(basis), Inf) < tol
  @test moments(basis)[1] ≈ sqrt(T(volume(ReferenceElement(Ω)))) && all(iszero, moments(basis)[2:end])
  @test V[:,1] == evaluate(basis, points[1])
end

@testset "Basis at the boundary ($(nameof(typeof(Ω))))" for Ω in BASIS_DOMAINS[2:end]
  # the coordinates collapse in some vertices and edges
  corners = coordinates(ReferenceElement(Ω))
  center = sum(corners) / length(corners)
  boundary = [(x + y) / 2 for x in corners for y in corners]
  for T in (Float32, Float64, BigFloat)
    basis, reference = ModalPolySet(T, Ω, 9), ModalPolySet(BigFloat, Ω, 9)
    for x in boundary
      values = evaluate(basis, T.(x))
      @test all(isfinite, values)
      @test values ≈ evaluate(reference, BigFloat.(x)) rtol=100*eps(T)
      # continuous
      nearby = T.(x + sqrt(eps(T)) * (center - x))
      @test values ≈ evaluate(basis, nearby) rtol=1e4*sqrt(eps(T))
    end
  end
end

@testset "Jacobi basis at the boundary ($(nameof(typeof(Ω))))" for Ω in BASIS_DOMAINS[2:end]
  # Both bases span the same polynomials. The linear map between them is computed from interior points.
  p = 5
  modal = ModalPolySet(BigFloat, Ω, p)
  points, weights = collapsed_gauss(BigFloat, Ω, p+2)
  corners = coordinates(ReferenceElement(Ω))
  C = evaluate(JacobiPolySet(BigFloat, Ω, p), points) * Diagonal(weights) * evaluate(modal, points)'
  for T in (Float64, BigFloat)
    basis = JacobiPolySet(T, Ω, p)
    for x in corners, y in corners, t in (0, 1//4, 1//2)
      z = (1-t)*x + t*y
      values = evaluate(basis, T.(z))
      @test all(isfinite, values)
      @test values ≈ C * evaluate(modal, BigFloat.(z)) rtol=1000*eps(T)
    end
  end
end

@testset "Derivatives of the basis ($(nameof(typeof(Ω))))" for Ω in BASIS_DOMAINS[2:end]
  basis = ModalPolySet(BigFloat, Ω, 6)
  # the coordinates collapse in some vertices
  for x in [coordinates(ReferenceElement(Ω)); [fill(-0.4, dimension(Ω))]]
    y = BigFloat.(x)
    @test gradient(basis, y) ≈ gradient(NoGradient(basis), y) rtol=1e-48
    @test gradient(ModalPolySet(Ω, 6), Float64.(x)) ≈ gradient(basis, y) rtol=1e-13
  end
  @test_throws DimensionMismatch gradient!(zeros(BigFloat, 2, 2), basis, zeros(BigFloat, dimension(Ω)))
end
@test gradient(ModalPolySet(Point(), 3), Float64[]) == zeros(1, 0)

@testset "Interface of the bases" begin
  basis = ModalPolySet(Point(), 3)
  @test length(basis) == 1 && moments(basis) == [1.0] && evaluate(basis, Float64[]) == [1.0]

  for B in (ModalPolySet, JacobiPolySet, MonomialPolySet), Ω in BASIS_DOMAINS[2:end]
    basis = B(Ω, 3)
    x = fill(-0.4, dimension(Ω))
    @test domain(basis) == Ω && degree(basis) == 3
    @test length(basis) == length(moments(basis)) == length(evaluate(basis, x))
    @test evaluate(basis, [x, x/2]) == [evaluate(basis, x) evaluate(basis, x/2)]
    @test_throws DimensionMismatch evaluate!(zeros(2), basis, x)
    @test_throws DimensionMismatch evaluate!(zeros(length(basis), 2), basis, [x])
    @test QuadAtlas._basis(basis, Float64, Ω, 3) === basis
    @test_throws ArgumentError QuadAtlas._basis(basis, Float64, Ω, 4)
    @test_throws ArgumentError QuadAtlas._basis(basis, Float64, Point(), 3)
  end
  @test_throws ArgumentError ModalPolySet(Line(), -1)
end

@testset "Accuracy of a rule" begin
  T = Float64
  # the rule with the center as the only point is exact for degree 1
  qr = QuadratureRule(Quadrilateral(), 2, [SVector(0.0, 0.0)], [4.0])
  # degree 2: the mean value of (3x²-1)√5/2 is 0, the rule gives -√5/2, the same for y
  @test quadratureAccuracy(qr) ≈ sqrt(5)/2
  @test quadratureAccuracy(qr; metric=:l2) ≈ sqrt(5/2)
  @test quadratureAccuracy(qr; metric=:scaled) ≈ 1
  @test_throws ArgumentError quadratureAccuracy(qr; metric=:other)
  @test !testQuadratureRule(qr) && testQuadratureRule(qr; tol=2)

  # independent of the reference element
  unit = transform(qr, ReferenceElement(Quadrilateral, SVector{2,T}[[0,0], [1,0], [0,1], [1,1]], [[1,3], [2,4], [1,2], [3,4]], 1.0))
  @test quadratureAccuracy(unit) ≈ quadratureAccuracy(qr)

  # both bases find the same errors and the same weights
  points, weights = collapsed_gauss(T, Triangle(), 4)
  exact = QuadratureRule(Triangle(), 6, points, weights)
  for basis in (ModalPolySet, JacobiPolySet, ModalPolySet(Triangle(), 6))
    @test quadratureAccuracy(exact; basis) < 1e-12
    @test sum(getWeights(Triangle(), 6, points; basis)) ≈ 2
  end
  @test_throws ArgumentError quadratureAccuracy(exact; basis=ModalPolySet(Triangle(), 5))
end

@testset "Monomials ($(nameof(typeof(Ω))))" for Ω in BASIS_DOMAINS[2:end]
  p = 6
  basis = MonomialPolySet(BigFloat, Ω, p)
  @test moments(basis)[1] ≈ volume(ReferenceElement(Ω))
  points, weights = collapsed_gauss(BigFloat, Ω, p+2)
  V = evaluate(basis, points)
  @test norm(V * weights - moments(basis), Inf) < 1e-70

  # both bases span the same polynomials, and the same linear map relates their integrals
  modal = ModalPolySet(BigFloat, Ω, p)
  C = (evaluate(modal, points) * Diagonal(weights) * V')'
  @test norm(C * evaluate(modal, points) - V, Inf) < 1e-70
  @test norm(C * moments(modal) - moments(basis), Inf) < 1e-70
end

@testset "Shape functions ($(nameof(typeof(Ω))))" for Ω in BASIS_DOMAINS[2:end]
  lagrange = QuadAtlas._lagrange
  corners = coordinates(ReferenceElement(Ω))
  for (i, x) in enumerate(corners)
    @test lagrange(Ω, 1, Float64.(x)) ≈ [i == j for j in eachindex(corners)]
  end
  for k in 0:(Ω isa Union{Triangle,Tetrahedron} ? 3 : 1)
    @test sum(lagrange(Ω, k, fill(-0.4, dimension(Ω)))) ≈ 1
  end
end
