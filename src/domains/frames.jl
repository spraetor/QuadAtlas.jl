# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using LinearAlgebra: det, inv, norm
using StaticArrays: SMatrix, SVector

"""
    AffineMap{m,n,T}

The affine map `x ↦ y₀ + A*(x - x₀)` from `m` to `n` dimensions. The anchor points `x₀` and `y₀`
avoid the cancellation that a constant shift would cause far away from the origin.
"""
struct AffineMap{m,n,T<:Real,L}
  A::SMatrix{n,m,T,L}
  x0::SVector{m,T}
  y0::SVector{n,T}
end

(F::AffineMap{m,n,T})(x::AbstractVector) where {m,n,T} = F.y0 + F.A * (SVector{m}(x) - F.x0)

"""
    volumeFactor(F::AffineMap)

The factor by which the map changes volumes: the absolute value of the determinant of its
matrix `A`, or `√det(AᵀA)` if the image has a higher dimension.
"""
volumeFactor(F::AffineMap{m,m}) where {m} = abs(det(F.A))
volumeFactor(F::AffineMap) = sqrt(det(F.A' * F.A))

# Vertices of the reference element, the first one connected to the others by linearly
# independent vectors.
_frame_vertices(Ω::Union{Point,AbstractSimplex}) = ntuple(identity, dimension(Ω)+1)
_frame_vertices(::Line) = (1,2)
_frame_vertices(::Quadrilateral) = (1,2,3)
_frame_vertices(::Hexahedron) = (1,2,3,5)
_frame_vertices(::Prism) = (1,2,3,4)
_frame_vertices(::Pyramid) = (1,2,3,5)

# The matrix with the columns `v[j] - v[1]` for all vertices `j` in `idx` after the first one.
_edges(::Type{T}, v, idx, ::Val{n}, ::Val{m}) where {T,n,m} =
  SMatrix{n,m,T}(ntuple(k -> T(v[idx[fld1(k,n)+1]][mod1(k,n)]) - T(v[idx[1]][mod1(k,n)]), Val(n*m)))

"""
    AffineMap(::Type{T}, ref::ReferenceElement, corners::AbstractVector)

The affine map with the number type `T` that maps the vertices of `ref` to `corners`, in the
same order. An `ArgumentError` is thrown if there is no such map, or if the vertices of `ref` are
degenerate.
"""
function AffineMap(::Type{T}, ref::ReferenceElement{Ω}, corners::AbstractVector) where {T<:AbstractFloat,Ω<:AbstractDomain}
  vertices = coordinates(ref)
  length(corners) == length(vertices) ||
    throw(DimensionMismatch("A $(nameof(Ω)) has $(length(vertices)) corners, got $(length(corners))."))
  return _affine_map(T, ref, corners, Val(dimension(Ω)), Val(length(first(corners))))
end

function _affine_map(::Type{T}, ref::ReferenceElement{Ω}, corners, ::Val{m}, ::Val{n}) where {T,Ω,m,n}
  idx = _frame_vertices(Ω())
  vertices = coordinates(ref)
  x0, y0 = SVector{m,T}(vertices[1]), SVector{n,T}(corners[1])
  m == 0 && return AffineMap(SMatrix{n,m,T}(), x0, y0)

  E = _edges(T, vertices, idx, Val(m), Val(m))
  _isdegenerate(E) && throw(ArgumentError("The vertices of the reference element are degenerate."))
  F = AffineMap(_edges(T, corners, idx, Val(n), Val(m)) * inv(E), x0, y0)

  # the remaining vertices are not used above
  size = maximum(y -> norm(SVector{n,T}(y) - y0), corners)
  all(norm(F(x) - SVector{n,T}(y)) <= _frame_tol(T) * size for (x, y) in zip(vertices, corners)) ||
    throw(ArgumentError("The corners are not an affine image of the vertices of the reference element."))
  return F
end

# Four digits may be lost to rounding errors. Float16 has only three digits, so there is a limit.
_frame_tol(::Type{T}) where {T<:AbstractFloat} = min(10_000 * eps(T), T(1//32))

_isdegenerate(E::SMatrix{m,m,T}) where {m,T} =
  !(abs(det(E)) > _frame_tol(T) * prod(ntuple(j -> norm(E[:,j]), Val(m))))

"""
    frameMap([T,] refIn::ReferenceElement, refOut::ReferenceElement)

The [`AffineMap`](@ref) that maps the reference element `refIn` to `refOut`. The number type `T`
is by default the floating point type of the coordinates of both elements.

The vertices are matched by their numbers. An `ArgumentError` is thrown if

- the reference elements have different domains, or facets that are not those of the domain,
- the vertices of one of the elements are degenerate, or not related by an affine map, or
- the volume of one of the elements does not agree with its vertices.

# Example
```jldoctest
julia> F = frameMap(ReferenceElement(Line()), ReferenceElement(Line, [[0], [1]], [[1], [2]], 1));

julia> F([-1.0]), F([0.5])
([0.0], [0.75])
```
"""
function frameMap(::Type{T}, refIn::ReferenceElement{Ω}, refOut::ReferenceElement{Ω}) where {T<:AbstractFloat,Ω<:AbstractDomain}
  # comparing only both elements would not find the same error in both of them
  _check_frame(T, refIn)
  _check_frame(T, refOut)
  return AffineMap(T, refIn, coordinates(refOut))
end

# Compare the facets, vertices and volume of `ref` with the canonical reference element.
function _check_frame(::Type{T}, ref::ReferenceElement{Ω}) where {T<:AbstractFloat,Ω<:AbstractDomain}
  canonical_ref = ReferenceElement(Ω())
  _incidence(ref) == _incidence(canonical_ref) ||
    throw(ArgumentError("The facets of the reference element do not have the vertices of the facets of a $(nameof(Ω))."))
  F = AffineMap(T, canonical_ref, coordinates(ref))
  _isdegenerate(F.A) && throw(ArgumentError("The vertices of the reference element are degenerate."))
  vol = volumeFactor(F) * T(volume(canonical_ref))
  abs(vol - T(volume(ref))) <= _frame_tol(T) * vol ||
    throw(ArgumentError("The volume of the reference element is $(volume(ref)), but its vertices have the volume $(vol)."))
  return nothing
end

frameMap(refIn::ReferenceElement, refOut::ReferenceElement) =
  frameMap(float(promote_type(ctype(refIn), ctype(refOut))), refIn, refOut)

frameMap(::Type{T}, ::ReferenceElement{Ω1}, ::ReferenceElement{Ω2}) where {T<:AbstractFloat,Ω1,Ω2} =
  throw(ArgumentError("The reference elements have different domains $(nameof(Ω1)) and $(nameof(Ω2))."))

# The vertices of the facets, independent of the order of the facets and of their vertices.
_incidence(ref::ReferenceElement) = Set(Set.(facets(ref)))

# Whether the reference elements have the same vertices, facets and volume in the same order, up
# to rounding to the number type `T`.
_same_frame(::Type{T}, a::ReferenceElement{Ω}, b::ReferenceElement{Ω}) where {T<:Real,Ω<:AbstractDomain} =
  T(volume(a)) == T(volume(b)) && facets(a) == facets(b) && length(coordinates(a)) == length(coordinates(b)) &&
    all(length(x) == length(y) && all(T(xᵢ) == T(yᵢ) for (xᵢ, yᵢ) in zip(x, y)) for (x, y) in zip(coordinates(a), coordinates(b)))
_same_frame(::Type, ::ReferenceElement, ::ReferenceElement) = false

# The map from `ref` to the canonical reference element, for points with the number type `T`.
function _to_canonical(ref::ReferenceElement, ::Type{T}) where {T<:Real}
  Tf = float(T)
  refOut = ReferenceElement(domain(ref))
  return _same_frame(Tf, ref, refOut) ? identity : frameMap(Tf, ref, refOut)
end

volumeFactor(::typeof(identity)) = 1

"""
    ReferenceElement(domain::AbstractDomain)
    ReferenceElement(domain::AbstractDomain, corners::AbstractVector)

The reference element of this package, or the one with the given `corners`, for example that of another finite element library. The corners must be an affine
image of the vertices of `ReferenceElement(domain)` in the same order. The facets are numbered as in this package, and the volume is computed.

# Example
```jldoctest
julia> ref = ReferenceElement(Triangle(), [[0, 1], [0, 0], [1, 0]]);

julia> volume(ref)
1//2
```
"""
function ReferenceElement(Ω::AbstractDomain, corners::AbstractVector)
  ref, d = ReferenceElement(Ω), dimension(Ω)
  length(corners) == length(ref.coordinates) ||
    throw(DimensionMismatch("A $(nameof(typeof(Ω))) has $(length(ref.coordinates)) vertices, got $(length(corners))."))
  all(x -> length(x) == d, corners) || throw(DimensionMismatch("The vertices of a $(nameof(typeof(Ω))) must have $d coordinates."))
  T = d == 0 ? Int : mapreduce(eltype, promote_type, corners)
  coords = [SVector{d,T}(x) for x in corners]
  AffineMap(float(T), ref, coords)   # throws if they are not an affine image
  S = T <: Union{Integer,Rational} ? Rational{Int} : T
  idx = _frame_vertices(Ω)
  scale(v) = d == 0 ? one(S) : abs(det(_edges(S, v, idx, Val(d), Val(d))))
  return ReferenceElement(typeof(Ω), coords, ref.facets, scale(coords) / scale(ref.coordinates) * S(ref.volume))
end
