# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using StaticArrays: SVector

"""
    AffineGeometry(ref::ReferenceElement, corners::AbstractVector)

The affine map from the reference element `ref` to the element with the given `corners`, one for
each vertex of `ref`. The corners can have a higher dimension than `ref`. An `ArgumentError` is
thrown if the corners are not an affine image of the vertices, for example for a general
quadrilateral, see [`MultiLinearGeometry`](@ref).

# Example
```jldoctest
julia> geo = AffineGeometry(ReferenceElement(Line()), [[1.0,0.0], [3.0,2.0]]);

julia> geo([0.0])
2-element StaticArraysCore.SVector{2, Float64} with indices SOneTo(2):
 2.0
 1.0
```
"""
struct AffineGeometry{Ω<:AbstractDomain,mydim,cdim,T<:Real,L} <: AbstractGeometry
  refElement::ReferenceElement{Ω}
  map::AffineMap{mydim,cdim,T,L}
end

AffineGeometry(ref::ReferenceElement, corners::AbstractVector{<:AbstractVector{T}}) where {T<:Real} =
  AffineGeometry(ref, AffineMap(float(T), ref, corners))

domaintype(::AffineGeometry{Ω}) where {Ω<:AbstractDomain} = Ω
domain(::AffineGeometry{Ω}) where {Ω<:AbstractDomain} = Ω()

"""
    (geo::AffineGeometry)(x::AbstractVector)

The image of the point `x`, given in the coordinates of the reference element of `geo`.
"""
(geo::AffineGeometry)(x::AbstractVector) = geo.map(x)


"""
    MultiLinearGeometry(ref::ReferenceElement, corners::Vector{<:SVector})

The map from the reference element `ref` to the element with the given `corners`, one for each
vertex of `ref`, by linear combination of the corners with the Lagrange shape functions of degree
one. On a simplex, this is an [`AffineGeometry`](@ref).

In general, this map is not affine. A quadrature rule can therefore not be mapped to the element
by scaling its weights with a constant factor.
"""
struct MultiLinearGeometry{Ω<:AbstractDomain,cdim,T<:Real,F} <: AbstractGeometry
  refElement::ReferenceElement{Ω}
  corners::Vector{SVector{cdim,T}}
  toCanonical::F  # the shape functions are defined on the canonical reference element
end

function MultiLinearGeometry(ref::ReferenceElement, corners::Vector{SVector{cdim,T}}) where {cdim,T<:Real}
  n = length(coordinates(ref))
  length(corners) == n || throw(DimensionMismatch("The reference element has $n vertices, got $(length(corners)) corners."))
  return MultiLinearGeometry(ref, corners, _to_canonical(ref, T))
end

MultiLinearGeometry(ref::ReferenceElement{<:AbstractSimplex}, corners::Vector{SVector{cdim,T}}) where {cdim,T<:Real} =
  AffineGeometry(ref, corners)

domaintype(::MultiLinearGeometry{Ω}) where {Ω<:AbstractDomain} = Ω
domain(::MultiLinearGeometry{Ω}) where {Ω<:AbstractDomain} = Ω()

"""
    (geo::MultiLinearGeometry)(x::AbstractVector)

The image of the point `x`, given in the coordinates of the reference element of `geo`.
"""
function (geo::MultiLinearGeometry)(x::AbstractVector)
  ϕs = _lagrange(domain(geo), 1, geo.toCanonical(x))
  return sum(ϕᵢ * cᵢ for (ϕᵢ,cᵢ) in zip(ϕs,geo.corners))
end
