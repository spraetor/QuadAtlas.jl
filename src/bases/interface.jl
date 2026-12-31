# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    AbstractPolySet

A basis of the polynomials up to a total degree on the canonical reference element of a domain. A
subtype `B` can be constructed by `B([T,] domain, degree)` with the number type `T`, by default
`Float64`, and implements the functions

- `domain(basis)`: the domain
- `degree(basis)`: the largest total degree of the polynomials
- `length(basis)`: the number of basis functions
- `moments(basis)`: the integrals of the basis functions over the canonical reference element
- `evaluate!(values, basis, x)`: the values of the basis functions in the point `x`

The basis functions are in the same order in `moments` and `evaluate!`. Points are given in Cartesian
coordinates of the canonical reference element.
"""
AbstractPolySet

"""
    degree(basis::AbstractPolySet)

The largest total degree of the polynomials that are spanned by the basis.
"""
function degree end

"""
    moments(basis::AbstractPolySet)

The vector of the integrals of all basis functions over the canonical reference element.
"""
function moments end

"""
    evaluate!(values::AbstractVector, basis::AbstractPolySet, x::AbstractVector)
    evaluate!(values::AbstractMatrix, basis::AbstractPolySet, points)

Write the values of all basis functions in the point `x` to `values`. For several points, column
`j` contains the values in the `j`th point.
"""
function evaluate! end

function evaluate!(values::AbstractMatrix, basis::AbstractPolySet, points)
  size(values) == (length(basis), length(points)) ||
    throw(DimensionMismatch("Expected a $(length(basis))×$(length(points)) matrix, got $(size(values))."))
  for (j, x) in enumerate(points)
    evaluate!(view(values, :, j), basis, x)
  end
  return values
end

"""
    evaluate(basis::AbstractPolySet, x::AbstractVector{<:Real})
    evaluate(basis::AbstractPolySet, points::AbstractVector{<:AbstractVector})

The vector of the values of all basis functions in the point `x`, or a matrix with one column
for each point.
"""
evaluate(basis::AbstractPolySet, x::AbstractVector{S}) where {S<:Real} =
  evaluate!(Vector{promote_type(ctype(basis), S)}(undef, length(basis)), basis, x)
evaluate(basis::AbstractPolySet, points::AbstractVector{P}) where {S<:Real,P<:AbstractVector{S}} =
  evaluate!(Matrix{promote_type(ctype(basis), S)}(undef, length(basis), length(points)), basis, points)

# The basis for a computation with the number type `T`: `basis` is either a type of basis, or a
# basis that must fit to the domain and the degree.
_basis(B::Type{<:AbstractPolySet}, ::Type{T}, Ω::AbstractDomain, p::Integer) where {T} = B(T, Ω, p)

function _basis(basis::AbstractPolySet, ::Type, Ω::AbstractDomain, p::Integer)
  domain(basis) == Ω && degree(basis) == p ||
    throw(ArgumentError("Expected a basis of degree $p on a $(Symbol(Ω)), got degree $(degree(basis)) on a $(Symbol(domain(basis)))."))
  return basis
end
