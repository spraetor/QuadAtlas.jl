# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    AbstractPolySet

A basis of the polynomials up to a total degree on the canonical reference element of a domain. A
subtype `B` can be constructed by `B([T,] domain, degree)` with the number type `T`, by default
`Float64`, and implements the functions

- `domain(basis)`: the domain
- `degree(basis)`: the largest total degree of the polynomials
- `ctype(basis)`: the number type of the values, `T`
- `length(basis)`: the number of basis functions
- `moments(basis)`: the integrals of the basis functions over the canonical reference element
- `evaluate!(values, basis, x)`: the values of the basis functions in the point `x`
- `gradient!(gradients, basis, x)`: (optional) their derivatives in the point `x`, by default
  computed with finite differences

The basis functions are in the same order in all functions. Points are given in Cartesian
coordinates of the canonical reference element.
"""
AbstractPolySet

"""
    degree(rule)
    degree(basis::AbstractPolySet)

The largest total degree of the polynomials for which a rule is exact, or that are spanned by a basis. It is the total degree on all domains, also on the
quadrilateral, the hexahedron and the prism.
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

"""
    gradient!(gradients::AbstractMatrix, basis::AbstractPolySet, x::AbstractVector)

Write the derivatives of all basis functions in the point `x` to `gradients`, with one row for each
basis function and one column for each coordinate. They are exact up to rounding errors for a
[`ModalPolySet`](@ref). For other bases, they are computed with central differences and have an error
of about `eps(T)^(2/3)`.
"""
function gradient!(gradients::AbstractMatrix{T}, basis::AbstractPolySet, x::AbstractVector) where {T<:Real}
  _check_gradients(gradients, basis, x)
  h = cbrt(eps(T))
  for l in eachindex(x)
    upper, lower = Vector{T}(x), Vector{T}(x)
    upper[l] += h
    lower[l] -= h
    # the difference of the rounded numbers, not 2h
    gradients[:, l] .= (evaluate(basis, upper) .- evaluate(basis, lower)) ./ (upper[l] - lower[l])
  end
  return gradients
end

_check_gradients(gradients, basis, x) = size(gradients) == (length(basis), length(x)) ||
  throw(DimensionMismatch("Expected a $(length(basis))×$(length(x)) matrix, got $(size(gradients))."))

"""
    gradient(basis::AbstractPolySet, x::AbstractVector)

The matrix of the derivatives of all basis functions in the point `x`, see [`gradient!`](@ref).
"""
gradient(basis::AbstractPolySet, x::AbstractVector{S}) where {S<:Real} =
  gradient!(Matrix{promote_type(ctype(basis), S)}(undef, length(basis), length(x)), basis, x)

# The basis for a computation with the number type `T`: `basis` is either a type of basis, or a
# basis that must fit to the domain and the degree.
_basis(B::Type{<:AbstractPolySet}, ::Type{T}, Ω::AbstractDomain, p::Integer) where {T} = B(T, Ω, p)

function _basis(basis::AbstractPolySet, ::Type, Ω::AbstractDomain, p::Integer)
  domain(basis) == Ω && degree(basis) == p ||
    throw(ArgumentError("Expected a basis of degree $p on a $(Symbol(Ω)), got degree $(degree(basis)) on a $(Symbol(domain(basis)))."))
  return basis
end
