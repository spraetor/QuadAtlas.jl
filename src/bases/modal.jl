# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Every basis function is a product of (at most) three factors
#
#   φ_ijk(x) = c_ijk * P_i(u₁,v₁) * P_j(u₂,v₂) * P_k(u₃,v₃),   i+j+k ≤ degree,
#
# where P_n(u,v) = vⁿ P_n^{(α,0)}(u/v) is a homogeneous Jacobi polynomial. Its recurrence contains
# no division by v, so it is also defined for v = 0, for example at the apex of a pyramid. The
# domains differ in the coordinates (u,v), the exponents α and the factor c_ijk.

"""
    ModalPolySet([T,] domain::AbstractDomain, degree::Integer)

An orthonormal basis of the polynomials up to the total `degree` on the canonical reference element
of `domain`, see [`AbstractPolySet`](@ref). The basis functions are

- line, quadrilateral, hexahedron: products of Legendre polynomials,
- triangle, tetrahedron: the Proriol–Koornwinder–Dubiner (PKD) basis,
- prism: products of the basis on the triangle with Legendre polynomials,
- pyramid: products of Legendre and Jacobi polynomials in collapsed coordinates.

The first basis function is constant. The integrals of all others are zero.
"""
struct ModalPolySet{Ω<:AbstractDomain,T<:Real} <: AbstractPolySet
  domain::Ω
  degree::Int
  factors::Vector{T}         # c_ijk in the order of the basis functions
  recurrence::Array{T,3}     # coefficients of the recurrence, by [:, n+1, α+1]
end

function ModalPolySet(::Type{T}, domain::Ω, degree::Integer) where {T<:Real,Ω<:AbstractDomain}
  degree >= 0 || throw(ArgumentError("The degree must not be negative, got $degree."))
  p = Int(degree)
  factors = T[sqrt(T(_squared_factor(domain, i...))) for i in _modes(domain, p)]

  # P_{n+1} = (a*u + b*v) * P_n - c*v² * P_{n-1}
  αmax = maximum(_exponent(domain, k, s) for k in 1:3, s in 0:p)
  recurrence = zeros(T, 3, p, αmax + 1)
  for α in 0:αmax, n in 0:p-1
    if n == 0
      a, b, c = (α+2)//2, α//2, 0//1
    else
      d = 2(n+1)*(n+α+1)*(2n+α)
      a, b, c = (2n+α)*(2n+α+1)*(2n+α+2)//d, (2n+α+1)*α^2//d, 2(n+α)*n*(2n+α+2)//d
    end
    recurrence[:, n+1, α+1] .= (a, b, c)
  end
  return ModalPolySet{Ω,T}(domain, p, factors, recurrence)
end

ModalPolySet(domain::AbstractDomain, degree::Integer) = ModalPolySet(Float64, domain, degree)

domain(B::ModalPolySet) = B.domain
degree(B::ModalPolySet) = B.degree
ctype(::ModalPolySet{Ω,T}) where {Ω,T} = T
Base.length(B::ModalPolySet) = length(B.factors)

function moments(B::ModalPolySet{Ω,T}) where {Ω,T}
  b = zeros(T, length(B))
  b[1] = B.factors[1] * T(volume(ReferenceElement(B.domain)))
  return b
end

# The indices (i,j,k) of the basis functions. Unused indices are zero.
function _modes(Ω::AbstractDomain, p::Integer)
  d = dimension(Ω)
  return [(i,j,k) for i in 0:(d >= 1 ? p : 0) for j in 0:(d >= 2 ? p-i : 0) for k in 0:(d >= 3 ? p-i-j : 0)]
end

# The coordinates (u,v) of the three factors
function _collapsed_coordinates(::Union{Triangle,Prism}, x)
  o = one(x[1])
  first2 = ((1 + 2x[1] + x[2])/2, (1 - x[2])/2), (x[2], o)
  return length(x) == 2 ? (first2..., (o, o)) : (first2..., (x[3], o))
end
_collapsed_coordinates(::Tetrahedron, x) =
  ((2 + 2x[1] + x[2] + x[3])/2, -(x[2] + x[3])/2), ((1 + 2x[2] + x[3])/2, (1 - x[3])/2), (x[3], one(x[3]))
_collapsed_coordinates(::Pyramid, x) = let h = (1 - x[3])/2
  (x[1], h), (x[2], h), (x[3], one(x[3]))
end
_collapsed_coordinates(::AbstractCube, x) = ntuple(i -> i <= length(x) ? (x[i], one(x[i])) : (one(x[1]), one(x[1])), Val(3))

# The exponent α of factor `k`, where `s` is the sum of the indices of the factors before
_exponent(::AbstractDomain, k, s) = 0
_exponent(::Union{Triangle,Prism}, k, s) = k == 2 ? 2s+1 : 0
_exponent(::Tetrahedron, k, s) = k == 1 ? 0 : 2s + k - 1
_exponent(::Pyramid, k, s) = k == 3 ? 2s+2 : 0

# c_ijk², from the integrals ∫ ((1-t)/2)^α P_n^{(α,0)}(t)² dt = 2/(2n+α+1)
_squared_factor(::Point, i, j, k) = 1//1
_squared_factor(::Line, i, j, k) = (2i+1)//2
_squared_factor(::Triangle, i, j, k) = (2i+1)*(i+j+1)//2
_squared_factor(::Quadrilateral, i, j, k) = (2i+1)*(2j+1)//4
_squared_factor(::Tetrahedron, i, j, k) = (2i+1)*(i+j+1)*(2i+2j+2k+3)//4
_squared_factor(::Hexahedron, i, j, k) = (2i+1)*(2j+1)*(2k+1)//8
_squared_factor(::Prism, i, j, k) = (2i+1)*(i+j+1)*(2k+1)//4
_squared_factor(::Pyramid, i, j, k) = (2i+1)*(2j+1)*(2i+2j+2k+3)//8

evaluate!(values::AbstractVector, B::ModalPolySet{Point}, x::AbstractVector) = fill!(values, B.factors[1])

evaluate!(values::AbstractVector, B::ModalPolySet, x::AbstractVector) = _evaluate!(values, B, x, _tables(B, x))

function evaluate!(values::AbstractMatrix, B::ModalPolySet, points)
  size(values) == (length(B), length(points)) ||
    throw(DimensionMismatch("Expected a $(length(B))×$(length(points)) matrix, got $(size(values))."))
  isempty(points) && return values
  tables = _tables(B, first(points))
  for (j, x) in enumerate(points)
    _evaluate!(view(values, :, j), B, x, tables)
  end
  return values
end

evaluate!(values::AbstractMatrix, B::ModalPolySet{Point}, points) = fill!(values, B.factors[1])

# Memory for the values of the three factors, by [n+1, s+1]
_tables(B::ModalPolySet{Ω,T}, x::AbstractVector{S}) where {Ω,T,S} =
  ntuple(_ -> zeros(promote_type(T, S), B.degree+1, B.degree+1), Val(3))

function _evaluate!(values::AbstractVector, B::ModalPolySet, x::AbstractVector, tables)
  length(values) == length(B) || throw(DimensionMismatch("The basis has $(length(B)) functions, got $(length(values)) values."))
  Ω, d, p = B.domain, dimension(B.domain), B.degree
  coordinates = _collapsed_coordinates(Ω, x)
  # without a dependency on `s`, one column is used for all `s`
  isconstant(k) = _exponent(Ω, k, 1) == _exponent(Ω, k, 0)
  column(k, s) = isconstant(k) ? 1 : s+1
  for k in 1:d
    for s in 0:(isconstant(k) ? 0 : p)
      _homogeneous_jacobi!(tables[k], s+1, B.recurrence, _exponent(Ω, k, s), p-s, coordinates[k]...)
    end
  end

  X, Y, Z = tables
  m = 1
  for i in 0:p, j in 0:(d >= 2 ? p-i : 0)
    XY = d >= 2 ? X[i+1,1] * Y[j+1,column(2,i)] : X[i+1,1]
    for k in 0:(d >= 3 ? p-i-j : 0)
      values[m] = d >= 3 ? XY * Z[k+1,column(3,i+j)] : XY
      m += 1
    end
  end
  values .*= B.factors
  return values
end

gradient!(gradients::AbstractMatrix{<:Real}, ::ModalPolySet{Point}, x::AbstractVector) = fill!(gradients, 0)

function gradient!(gradients::AbstractMatrix{<:Real}, B::ModalPolySet, x::AbstractVector)
  _check_gradients(gradients, B, x)
  Ω, d, p = B.domain, dimension(B.domain), B.degree
  coordinates = _collapsed_coordinates(Ω, x)
  U, V = _coordinate_slopes(eltype(gradients), Ω)

  isconstant(k) = _exponent(Ω, k, 1) == _exponent(Ω, k, 0)
  column(k, s) = isconstant(k) ? 1 : s+1
  P, Pᵤ, Pᵥ = _tables(B, x), _tables(B, x), _tables(B, x)
  for k in 1:d, s in 0:(isconstant(k) ? 0 : p)
    _homogeneous_jacobi!(P[k], s+1, B.recurrence, _exponent(Ω, k, s), p-s, coordinates[k]...)
    _homogeneous_jacobi_derivatives!(Pᵤ[k], Pᵥ[k], P[k], s+1, B.recurrence, _exponent(Ω, k, s), p-s, coordinates[k]...)
  end

  m = 1
  for i in 0:p, j in 0:(d >= 2 ? p-i : 0), k in 0:(d >= 3 ? p-i-j : 0)
    rows, cols = (i+1, j+1, k+1), (1, column(2, i), column(3, i+j))
    for l in 1:d
      derivative = zero(eltype(gradients))
      for r in 1:d
        iszero(U[r,l]) && iszero(V[r,l]) && continue
        term = U[r,l] * Pᵤ[r][rows[r],cols[r]] + V[r,l] * Pᵥ[r][rows[r],cols[r]]
        for q in 1:d
          q == r || (term *= P[q][rows[q],cols[q]])
        end
        derivative += term
      end
      gradients[m, l] = B.factors[m] * derivative
    end
    m += 1
  end
  return gradients
end

# The derivatives of the coordinates (u,v) of the factors (rows) by x (columns). They are affine functions
# of x, so the derivatives are the differences for the unit vectors, multiples of 1/2.
function _coordinate_slopes(::Type{T}, Ω::AbstractDomain) where {T}
  d = dimension(Ω)
  origin = _collapsed_coordinates(Ω, zeros(d))
  U, V = zeros(T, d, d), zeros(T, d, d)
  for l in 1:d
    unit = _collapsed_coordinates(Ω, Float64[i == l for i in 1:d])
    for r in 1:d
      U[r,l], V[r,l] = unit[r] .- origin[r]
    end
  end
  return U, V
end

# The derivatives of the functions in `P`, see below, by u and by v, from the derivative of the recurrence.
function _homogeneous_jacobi_derivatives!(Pᵤ, Pᵥ, P, col, recurrence, α, N, u, v)
  Pᵤ[1,col] = Pᵥ[1,col] = zero(eltype(P))
  for n in 0:N-1
    a, b, c = recurrence[1,n+1,α+1], recurrence[2,n+1,α+1], recurrence[3,n+1,α+1]
    t = a*u + b*v
    Pᵤ[n+2,col] = a * P[n+1,col] + t * Pᵤ[n+1,col]
    Pᵥ[n+2,col] = b * P[n+1,col] + t * Pᵥ[n+1,col]
    if n > 0
      Pᵤ[n+2,col] -= c * v^2 * Pᵤ[n,col]
      Pᵥ[n+2,col] -= c * (2v * P[n,col] + v^2 * Pᵥ[n,col])
    end
  end
end

# Write vⁿ P_n^{(α,0)}(u/v) for n = 0,…,N to column `col` of `P`.
function _homogeneous_jacobi!(P, col, recurrence, α, N, u, v)
  P[1,col] = one(eltype(P))
  v² = v * v
  for n in 0:N-1
    a, b, c = recurrence[1,n+1,α+1], recurrence[2,n+1,α+1], recurrence[3,n+1,α+1]
    P[n+2,col] = (a*u + b*v) * P[n+1,col]
    n > 0 && (P[n+2,col] -= c * v² * P[n,col])
  end
  return P
end

# The type of basis that is used to check rules and to compute weights if none is given.
const DEFAULT_BASIS = ModalPolySet
