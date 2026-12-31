# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using StaticArrays: @SMatrix, SVector

"""
    barycentricCoordinates(domain, x::AbstractVector)
    barycentricCoordinates(ref::ReferenceElement, x::AbstractVector)

The barycentric coordinates of the point `x` in the canonical reference element of a
simplex `domain`, or in the reference element `ref`. The coordinates are ordered like the
vertices and sum up to one.

On a prism, the result are the three barycentric coordinates in the triangle, followed by
the axial coordinate in ``[-1,1]``. There are no barycentric coordinates on the other
domains, see [`orbitCoordinates`](@ref) for a function that is defined on all domains.
"""
function barycentricCoordinates end

barycentricCoordinates(ref::ReferenceElement{<:Union{AbstractSimplex,Prism}}, x::AbstractVector{T}) where {T<:Real} =
  barycentricCoordinates(domain(ref), _to_canonical(ref, promote_type(T, ctype(ref)))(x))

# There is only one point in a zero-dimensional domain.
function barycentricCoordinates(::Point, x::AbstractVector{T}) where {T}
  @assert length(x) == 0
  return SVector{1,T}(one(T))
end

# Specializations for triangle reference domains
function barycentricCoordinates(::Triangle, x::AbstractVector)
  @assert length(x) == 2
  T = typeof(one(eltype(x))/2)
  return SVector{3,T}(-(x[1]+x[2])/2, (one(T)+x[1])/2, (one(T)+x[2])/2)
end

# Specializations for tetrahedron reference domains
function barycentricCoordinates(::Tetrahedron, x::AbstractVector)
  @assert length(x) == 3
  T = typeof(one(eltype(x))/2)
  return SVector{4,T}(
    -(one(T)+x[1]+x[2]+x[3])/2,
    (one(T)+x[1])/2,
    (one(T)+x[2])/2,
    (one(T)+x[3])/2,
  )
end

# Specializations for prism reference domains
function barycentricCoordinates(::Prism, x::AbstractVector)
  @assert length(x) == 3
  T = typeof(one(eltype(x))/2)
  return SVector{4,T}(
    -(x[1]+x[2])/2,
    (one(T)+x[1])/2,
    (one(T)+x[2])/2,
    x[3],
  )
end

"""
    orbitCoordinateType(::Type{T}, domain::AbstractDomain)

The type of a point in the coordinates that are used to describe the symmetry orbits on
`domain`, with the number type `T`:

- point, triangle, tetrahedron: barycentric coordinates
- prism: barycentric coordinates in the triangle and the axial coordinate in ``[-1,1]``
- line, quadrilateral, hexahedron, pyramid: Cartesian coordinates in the canonical
  reference element
"""
orbitCoordinateType(::Type{T}, ::Ω) where {T<:Real,Ω<:AbstractDomain} = SVector{dimension(Ω),T}
orbitCoordinateType(::Type{T}, ::Ω) where {T<:Real,Ω<:AbstractSimplex} = SVector{dimension(Ω)+1,T}
orbitCoordinateType(::Type{T}, ::Prism) where {T<:Real} = SVector{4,T}

"""
    orbitCoordinates(domain::AbstractDomain, x::AbstractVector)

Convert the Cartesian coordinates `x` in the canonical reference element of `domain` to the
coordinates of the symmetry orbits, see [`orbitCoordinateType`](@ref). This is the inverse
of [`cartesianCoordinates`](@ref).
"""
orbitCoordinates(::Ω, x::AbstractVector) where {Ω<:AbstractDomain} = SVector{dimension(Ω)}(x)
orbitCoordinates(domain::Union{AbstractSimplex,Prism}, x::AbstractVector) = barycentricCoordinates(domain, x)

"""
    cartesianCoordinates(domain::AbstractDomain, ξ::AbstractVector)

Convert the coordinates `ξ` of a point in a symmetry orbit, see
[`orbitCoordinateType`](@ref), to Cartesian coordinates in the canonical reference element
of `domain`. This is the inverse of [`orbitCoordinates`](@ref).

# Example
```jldoctest
julia> cartesianCoordinates(Triangle(), [0.5, 0.25, 0.25])
2-element StaticArraysCore.SVector{2, Float64} with indices SOneTo(2):
 -0.5
 -0.5
```
"""
cartesianCoordinates(::Ω, ξ::AbstractVector) where {Ω<:AbstractDomain} = SVector{dimension(Ω)}(ξ)

function cartesianCoordinates(::Point, ξ::AbstractVector{T}) where {T<:Real}
  @assert length(ξ) == 1
  return SVector{0,T}()
end

cartesianCoordinates(::Triangle, ξ::AbstractVector) =
  @SMatrix([-1 1 -1; -1 -1 1]) * ξ

cartesianCoordinates(::Tetrahedron, ξ::AbstractVector) =
  @SMatrix([-1 1 -1 -1; -1 -1 1 -1; -1 -1 -1 1]) * ξ

cartesianCoordinates(::Prism, ξ::AbstractVector) =
  @SMatrix([-1 1 -1 0; -1 -1 1 0; 0 0 0 1]) * ξ
