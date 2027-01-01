# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    checkInside(ref::ReferenceElement, x::AbstractVector, tol::Real)
    checkInside(ref::ReferenceElement, x::AbstractVector{T})

Check whether a point `x` lies inside the reference element `ref` or on its boundary, up to the
tolerance `tol`, by default [`boundaryTolerance`](@ref)`(T)`.

The point is first mapped to the canonical reference element. The tolerance applies there: to
the barycentric coordinates in a simplex and in the triangle of a prism, and to the Cartesian
coordinates otherwise. It does not depend on the size of `ref`.
"""
checkInside(ref::ReferenceElement, x::AbstractVector{T}, tol::Real=boundaryTolerance(T)) where {T<:Real} =
  _margin(domain(ref), _to_canonical(ref, T)(x)) >= -tol

"""
    checkStrictlyInside(ref::ReferenceElement, x::AbstractVector, tol::Real)
    checkStrictlyInside(ref::ReferenceElement, x::AbstractVector{T})

Check whether a point `x` lies strictly inside the reference element `ref`, with a distance to
the boundary of more than `tol`. The tolerance has the same meaning as in [`checkInside`](@ref).
"""
checkStrictlyInside(ref::ReferenceElement, x::AbstractVector{T}, tol::Real=boundaryTolerance(T)) where {T<:Real} =
  _margin(domain(ref), _to_canonical(ref, T)(x)) > tol

# Points with this distance to the boundary are on the boundary, see docs/src/format.md
const RULE_BOUNDARY_TOLERANCE = 1e-12

"""
    boundaryTolerance(::Type{T})

The default tolerance for the distance of a point to the boundary: a point with a distance of at most
this value is on the boundary. The value is `1e-12` as in the rule files, since published points on the
boundary are rounded. For number types with less precision it is `4*eps(T)`, and for exact numbers 0.
"""
boundaryTolerance(::Type{T}) where {T<:Real} = T <: AbstractFloat ? max(RULE_BOUNDARY_TOLERANCE, Float64(4 * eps(T))) : 0.0

# The distance of a point `x` in the canonical reference element to the boundary, negative outside

_margin(::Point, x::AbstractVector{T}) where {T} = zero(T)
_margin(::AbstractCube, x) = minimum(xᵢ -> min(1 + xᵢ, 1 - xᵢ), x)
_margin(Ω::AbstractSimplex, x) = minimum(λᵢ -> min(λᵢ, 1 - λᵢ), barycentricCoordinates(Ω, x))

function _margin(Ω::Prism, x)
  λ = barycentricCoordinates(Ω, x)
  return min(minimum(i -> min(λ[i], 1 - λ[i]), 1:3), 1 + λ[4], 1 - λ[4])
end

function _margin(::Pyramid, x)
  z = x[3]
  s = (1 - z)/2
  return min(1 + z, 1 - z, s - abs(x[1]), s - abs(x[2]))
end

# The distances of a point `x` in the canonical reference element to all facets, as affine functions of `x`

_facet_distances(::Point, x::AbstractVector{T}) where {T} = T[]
_facet_distances(::AbstractCube, x) = [1 .+ x; 1 .- x]
_facet_distances(Ω::AbstractSimplex, x) = collect(barycentricCoordinates(Ω, x))
_facet_distances(Ω::Prism, x) = let λ = barycentricCoordinates(Ω, x)
  [λ[1], λ[2], λ[3], 1 + λ[4], 1 - λ[4]]
end
_facet_distances(::Pyramid, x) = let s = (1 - x[3])/2
  [1 + x[3], s - x[1], s + x[1], s - x[2], s + x[2]]
end
