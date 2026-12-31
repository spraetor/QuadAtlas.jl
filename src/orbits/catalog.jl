# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using StaticArrays: SVector

"""
    OrbitKind{Ω,name,N,M}

A kind of symmetry orbit on the domain `Ω`: a function that maps `N` parameters to the
`M` points of the orbit. The kinds have no fields, everything is given by the type:

- `name`: the name of the kind as a `Symbol`, unique within the domain, see [`orbitName`](@ref)
- `N`: the number of parameters, see [`nparams`](@ref)
- `M`: the number of points, see [`multiplicity`](@ref)

Use [`expand`](@ref) to get the points of an orbit, and [`compact`](@ref) to get the
parameters from one of its points. All kinds of a domain are listed in its
[`orbitCatalog`](@ref).
"""
struct OrbitKind{Ω<:AbstractDomain,name,N,M} end

"""
    orbitName(kind::OrbitKind)

The name of the orbit kind in the catalog, for example `:s21`.
"""
orbitName(::OrbitKind{Ω,name}) where {Ω,name} = name

"""
    nparams(kind::OrbitKind)

The number of parameters of an orbit of this kind.
"""
nparams(::OrbitKind{Ω,name,N,M}) where {Ω,name,N,M} = N

"""
    multiplicity(kind::OrbitKind)

The number of points in an orbit of this kind.
"""
multiplicity(::OrbitKind{Ω,name,N,M}) where {Ω,name,N,M} = M

domaintype(::OrbitKind{Ω}) where {Ω} = Ω

Base.show(io::IO, k::OrbitKind{Ω}) where {Ω} = print(io, "OrbitKind(", Ω, ", :", orbitName(k), ")")

"""
    catalogName(domain::AbstractDomain)

The identifier of the orbit catalog. The names, the parameters and the points of the
kinds in a catalog do not change: an incompatible change needs a new identifier.
"""
catalogName(::AbstractDomain) = "FEQR-v1"

"""
    orbitCatalog(domain::AbstractDomain)

The tuple of all orbit kinds on `domain`.

The names follow the literature on simplices (`s21`, `s211`, …) and the naming in quadpy
for squares and cubes (`d4_a0`, `symm_rr0`, …), all in lowercase. The suffix `_pm` in a
prism denotes the two copies of a triangle orbit at the heights ±z, and `_z` in a
pyramid an orbit of the square at height z. The kind `plain` is a single point without
any symmetry. It has as many parameters as the domain has dimensions.
"""
function orbitCatalog end

orbitCatalog(::Point) = (
  OrbitKind{Point,:zero0,0,1}(),
)

orbitCatalog(::Line) = (
  OrbitKind{Line,:zero1,0,1}(),
  OrbitKind{Line,:symm_r,1,2}(),
  OrbitKind{Line,:plain,1,1}(),
)

orbitCatalog(::Triangle) = (
  OrbitKind{Triangle,:s3,0,1}(),
  OrbitKind{Triangle,:s21,1,3}(),
  OrbitKind{Triangle,:s111,2,6}(),
  OrbitKind{Triangle,:a3,2,3}(),
  OrbitKind{Triangle,:m12,2,2}(),
  OrbitKind{Triangle,:m13,2,2}(),
  OrbitKind{Triangle,:m23,2,2}(),
  OrbitKind{Triangle,:plain,2,1}(),
)

orbitCatalog(::Quadrilateral) = (
  OrbitKind{Quadrilateral,:zero2,0,1}(),
  OrbitKind{Quadrilateral,:d4_a0,1,4}(),
  OrbitKind{Quadrilateral,:d4_aa,1,4}(),
  OrbitKind{Quadrilateral,:d4_ab,2,8}(),
  OrbitKind{Quadrilateral,:plain,2,1}(),
)

orbitCatalog(::Tetrahedron) = (
  OrbitKind{Tetrahedron,:s4,0,1}(),
  OrbitKind{Tetrahedron,:s31,1,4}(),
  OrbitKind{Tetrahedron,:s22,1,6}(),
  OrbitKind{Tetrahedron,:s211,2,12}(),
  OrbitKind{Tetrahedron,:s1111,3,24}(),
  OrbitKind{Tetrahedron,:plain,3,1}(),
)

orbitCatalog(::Hexahedron) = (
  OrbitKind{Hexahedron,:zero3,0,1}(),
  OrbitKind{Hexahedron,:symm_r00,1,6}(),
  OrbitKind{Hexahedron,:symm_rrr,1,8}(),
  OrbitKind{Hexahedron,:symm_rr0,1,12}(),
  OrbitKind{Hexahedron,:symm_rs0,2,24}(),
  OrbitKind{Hexahedron,:symm_rrs,2,24}(),
  OrbitKind{Hexahedron,:symm_rst,3,48}(),
  OrbitKind{Hexahedron,:plain,3,1}(),
)

orbitCatalog(::Prism) = (
  OrbitKind{Prism,:s3,0,1}(),
  OrbitKind{Prism,:s3_pm,1,2}(),
  OrbitKind{Prism,:s21,1,3}(),
  OrbitKind{Prism,:s21_pm,2,6}(),
  OrbitKind{Prism,:s111,2,6}(),
  OrbitKind{Prism,:s111_pm,3,12}(),
  OrbitKind{Prism,:plain,3,1}(),
)

orbitCatalog(::Pyramid) = (
  OrbitKind{Pyramid,:zero2_z,1,1}(),
  OrbitKind{Pyramid,:d4_a0_z,2,4}(),
  OrbitKind{Pyramid,:d4_aa_z,2,4}(),
  OrbitKind{Pyramid,:d4_ab_z,3,8}(),
  OrbitKind{Pyramid,:plain,3,1}(),
)

"""
    orbitKind(domain::AbstractDomain, name::Symbol)

The orbit kind called `name` in the catalog of `domain`.
"""
function orbitKind(Ω::AbstractDomain, name::Symbol)
  for kind in orbitCatalog(Ω)
    orbitName(kind) === name && return kind
  end
  throw(ArgumentError("There is no orbit kind :$(name) on the domain $(typeof(Ω)). " *
    "Available kinds: $(join(map(orbitName, orbitCatalog(Ω)), ", "))"))
end

"""
    expand(kind::OrbitKind, params::AbstractVector)
    expand(::Type{T}, kind::OrbitKind, params)

The points of the orbit with the given parameters, as a static vector of points with the
number type `T` (by default the element type of `params`). The points are given in the
coordinates described in [`orbitCoordinateType`](@ref); use [`cartesianCoordinates`](@ref) to
get points in the canonical reference element.

# Example
```jldoctest
julia> expand(orbitKind(Triangle(), :s21), [0.25])
3-element StaticArraysCore.SVector{3, StaticArraysCore.SVector{3, Float64}} with indices SOneTo(3):
 [0.25, 0.25, 0.5]
 [0.25, 0.5, 0.25]
 [0.5, 0.25, 0.25]
```
"""
function expand(::Type{T}, kind::OrbitKind{Ω,name,N,M}, params) where {T<:Real,Ω,name,N,M}
  length(params) == N ||
    throw(DimensionMismatch("$(kind) has $(N) parameters, got $(length(params))"))
  return _points(kind, orbitCoordinateType(T, Ω()), ntuple(i -> T(params[i]), Val(N))...)
end

expand(kind::OrbitKind, params::AbstractVector{T}) where {T<:Real} = expand(T, kind, params)

"""
    compact(kind::OrbitKind, x::AbstractVector; atol)

The parameters of the orbit of this kind that contains the point `x`, as a tuple, or
`nothing` if `x` is not in such an orbit. The point is in an orbit if the difference to one
of its points is at most `atol` in every coordinate. By default, `atol` is
`1e4*eps(T)` for the number type `T` of `x`, but at most 1/32: the last four digits may be wrong due to
rounding errors. Give a larger value if the coordinates of `x` are known with fewer digits
than `T` has.

The same parameters are returned for all points of an orbit, up to rounding errors:
equal coordinates are averaged, signs are removed, and interchangeable parameters are
sorted. They can differ from the parameters that were used to [`expand`](@ref) the orbit.

# Example
```jldoctest
julia> compact(orbitKind(Triangle(), :s111), [0.7, 0.2, 0.1]; atol=1e-10)
(0.1, 0.2)

julia> compact(orbitKind(Triangle(), :s21), [0.7, 0.2, 0.1]; atol=1e-10) === nothing
true
```
"""
function compact(kind::OrbitKind{Ω}, x::AbstractVector; atol::Real=_default_atol(eltype(x))) where {Ω}
  T = typeof(one(eltype(x))/2)
  p = orbitCoordinateType(T, Ω())(x)
  params = _params(kind, p)
  return any(q -> maximum(abs, q - p) <= atol, expand(T, kind, params)) ? params : nothing
end

# Four digits lost to rounding errors. Much larger values accept rules that are only nearly
# symmetric: some rules in the database (LL24) differ from a symmetric one by 1e-10 to 1e-8.
_default_atol(::Type{T}) where {T<:AbstractFloat} = min(10_000 * eps(T), T(1//32))
_default_atol(::Type{<:Real}) = _default_atol(Float64)

# The points and the parameters of all kinds:
# - `_points(kind, P, params...)`: the points of the orbit, `P` is the type of a point
# - `_params(kind, p)`: the parameters of the orbit containing the point `p`. They are the
#   same for all points of the orbit. If `p` is not in such an orbit, they are meaningless.

# The two closest components of `p`, as their mean value, and the remaining components in
# their order.
function _pair(p::SVector{N}) where {N}
  i, j = 1, 2
  for k in 1:N-1, l in k+1:N
    if abs(p[k] - p[l]) < abs(p[i] - p[j])
      i, j = k, l
    end
  end
  rest = ntuple(k -> (l = k + (k >= i); p[l + (l >= j)]), Val(N-2))
  return (p[i] + p[j])/2, rest
end

# The mean value of the three closest of four components.
function _triple(p::SVector{4})
  q = sort(p)
  return q[2] - q[1] > q[4] - q[3] ? (q[2]+q[3]+q[4])/3 : (q[1]+q[2]+q[3])/3
end

_smallest(p::SVector, ::Val{N}) where {N} = (q = sort(p); ntuple(i -> q[i], Val(N)))

_triangle(p::SVector{4}) = SVector(p[1], p[2], p[3])

# --- Point -----------------------------------------------------------------------------
_points(::OrbitKind{Point,:zero0}, ::Type{P}) where {P} = SVector{1,P}((P(1),))
_params(::OrbitKind{Point,:zero0}, p) = ()


# --- Line: Cartesian coordinate --------------------------------------------------------
_points(::OrbitKind{Line,:zero1}, ::Type{P}) where {P} = SVector{1,P}((P(0),))
_params(::OrbitKind{Line,:zero1}, p) = ()

_points(::OrbitKind{Line,:symm_r}, ::Type{P}, a::T) where {T,P} = SVector{2,P}(
  P(a),
  P(-a))
_params(::OrbitKind{Line,:symm_r}, p) = (abs(p[1]),)

_points(::OrbitKind{Line,:plain}, ::Type{P}, a::T) where {T,P} = SVector{1,P}((P(a),))
_params(::OrbitKind{Line,:plain}, p) = (p[1],)


# --- Triangle: barycentric coordinates -------------------------------------------------
_points(::OrbitKind{Triangle,:s3}, ::Type{P}) where {P} = SVector{1,P}((P(1//3,1//3,1//3),))
_params(::OrbitKind{Triangle,:s3}, p) = ()

_points(::OrbitKind{Triangle,:s21}, ::Type{P}, a::T) where {T,P} = SVector{3,P}(
  P(a,a,T(1)-2*a),
  P(a,T(1)-2*a,a),
  P(T(1)-2*a,a,a))
_params(::OrbitKind{Triangle,:s21}, p) = (_pair(p)[1],)

_points(::OrbitKind{Triangle,:s111}, ::Type{P}, a::T, b::T) where {T,P} = SVector{6,P}(
  P(a,b,T(1)-a-b),
  P(a,T(1)-a-b,b),
  P(T(1)-a-b,a,b),
  P(b,a,T(1)-a-b),
  P(b,T(1)-a-b,a),
  P(T(1)-a-b,b,a))
_params(::OrbitKind{Triangle,:s111}, p) = _smallest(p, Val(2))

_points(::OrbitKind{Triangle,:a3}, ::Type{P}, a::T, b::T) where {T,P} = SVector{3,P}(
  P(a,b,T(1)-a-b),
  P(b,T(1)-a-b,a),
  P(T(1)-a-b,a,b))
_params(::OrbitKind{Triangle,:a3}, p) = let i = argmin(p); (p[i],p[mod1(i+1,3)]) end

_points(::OrbitKind{Triangle,:m12}, ::Type{P}, a::T, b::T) where {T,P} = SVector{2,P}(
  P(a,b,T(1)-a-b),
  P(b,a,T(1)-a-b))
_params(::OrbitKind{Triangle,:m12}, p) = minmax(p[1],p[2])

_points(::OrbitKind{Triangle,:m13}, ::Type{P}, a::T, b::T) where {T,P} = SVector{2,P}(
  P(a,b,T(1)-a-b),
  P(T(1)-a-b,b,a))
_params(::OrbitKind{Triangle,:m13}, p) = (min(p[1],p[3]),p[2])

_points(::OrbitKind{Triangle,:m23}, ::Type{P}, a::T, b::T) where {T,P} = SVector{2,P}(
  P(a,b,T(1)-a-b),
  P(a,T(1)-a-b,b))
_params(::OrbitKind{Triangle,:m23}, p) = (p[1],min(p[2],p[3]))

_points(::OrbitKind{Triangle,:plain}, ::Type{P}, a::T, b::T) where {T,P} = SVector{1,P}((P(a,b,T(1)-a-b),))
_params(::OrbitKind{Triangle,:plain}, p) = (p[1],p[2])


# --- Quadrilateral: Cartesian coordinates ----------------------------------------------
_points(::OrbitKind{Quadrilateral,:zero2}, ::Type{P}) where {P} = SVector{1,P}((P(0,0),))
_params(::OrbitKind{Quadrilateral,:zero2}, p) = ()

_points(::OrbitKind{Quadrilateral,:d4_a0}, ::Type{P}, a::T) where {T,P} = SVector{4,P}(
  P(a,0),
  P(-a,0),
  P(0,a),
  P(0,-a))
_params(::OrbitKind{Quadrilateral,:d4_a0}, p) = (max(abs(p[1]),abs(p[2])),)

_points(::OrbitKind{Quadrilateral,:d4_aa}, ::Type{P}, a::T) where {T,P} = SVector{4,P}(
  P(a,a),
  P(-a,a),
  P(a,-a),
  P(-a,-a))
_params(::OrbitKind{Quadrilateral,:d4_aa}, p) = ((abs(p[1])+abs(p[2]))/2,)

_points(::OrbitKind{Quadrilateral,:d4_ab}, ::Type{P}, a::T, b::T) where {T,P} = SVector{8,P}(
  P(a,b),
  P(b,a),
  P(-a,b),
  P(b,-a),
  P(a,-b),
  P(-b,a),
  P(-a,-b),
  P(-b,-a))
_params(::OrbitKind{Quadrilateral,:d4_ab}, p) = minmax(abs(p[1]),abs(p[2]))

_points(::OrbitKind{Quadrilateral,:plain}, ::Type{P}, a::T, b::T) where {T,P} = SVector{1,P}((P(a,b),))
_params(::OrbitKind{Quadrilateral,:plain}, p) = (p[1],p[2])


# --- Tetrahedron: barycentric coordinates ----------------------------------------------
_points(::OrbitKind{Tetrahedron,:s4}, ::Type{P}) where {P} = SVector{1,P}((P(1//4,1//4,1//4,1//4),))
_params(::OrbitKind{Tetrahedron,:s4}, p) = ()

_points(::OrbitKind{Tetrahedron,:s31}, ::Type{P}, a::T) where {T,P} = SVector{4,P}(
  P(a,a,a,T(1)-3*a),
  P(a,a,T(1)-3*a,a),
  P(a,T(1)-3*a,a,a),
  P(T(1)-3*a,a,a,a))
_params(::OrbitKind{Tetrahedron,:s31}, p) = (_triple(p),)

_points(::OrbitKind{Tetrahedron,:s22}, ::Type{P}, a::T) where {T,P} = SVector{6,P}(
  P(a,a,1//2-a,1//2-a),
  P(a,1//2-a,a,1//2-a),
  P(1//2-a,a,a,1//2-a),
  P(a,1//2-a,1//2-a,a),
  P(1//2-a,a,1//2-a,a),
  P(1//2-a,1//2-a,a,a))
_params(::OrbitKind{Tetrahedron,:s22}, p) = let q = sort(p); ((q[1]+q[2])/2,) end

_points(::OrbitKind{Tetrahedron,:s211}, ::Type{P}, a::T, b::T) where {T,P} = SVector{12,P}(
  P(a,a,b,T(1)-2*a-b),
  P(a,b,a,T(1)-2*a-b),
  P(b,a,a,T(1)-2*a-b),
  P(a,a,T(1)-2*a-b,b),
  P(a,T(1)-2*a-b,a,b),
  P(T(1)-2*a-b,a,a,b),
  P(a,b,T(1)-2*a-b,a),
  P(b,a,T(1)-2*a-b,a),
  P(a,T(1)-2*a-b,b,a),
  P(b,T(1)-2*a-b,a,a),
  P(T(1)-2*a-b,a,b,a),
  P(T(1)-2*a-b,b,a,a))
_params(::OrbitKind{Tetrahedron,:s211}, p) = let (a, rest) = _pair(p); (a, minimum(rest)) end

_points(::OrbitKind{Tetrahedron,:s1111}, ::Type{P}, a::T, b::T, c::T) where {T,P} = SVector{24,P}(
  P(a,b,c,T(1)-a-b-c),
  P(a,c,b,T(1)-a-b-c),
  P(c,a,b,T(1)-a-b-c),
  P(c,b,a,T(1)-a-b-c),
  P(b,a,c,T(1)-a-b-c),
  P(b,c,a,T(1)-a-b-c),
  P(a,b,T(1)-a-b-c,c),
  P(a,c,T(1)-a-b-c,b),
  P(c,a,T(1)-a-b-c,b),
  P(c,b,T(1)-a-b-c,a),
  P(b,a,T(1)-a-b-c,c),
  P(b,c,T(1)-a-b-c,a),
  P(a,T(1)-a-b-c,b,c),
  P(a,T(1)-a-b-c,c,b),
  P(c,T(1)-a-b-c,a,b),
  P(c,T(1)-a-b-c,b,a),
  P(b,T(1)-a-b-c,a,c),
  P(b,T(1)-a-b-c,c,a),
  P(T(1)-a-b-c,a,b,c),
  P(T(1)-a-b-c,a,c,b),
  P(T(1)-a-b-c,c,a,b),
  P(T(1)-a-b-c,c,b,a),
  P(T(1)-a-b-c,b,a,c),
  P(T(1)-a-b-c,b,c,a))
_params(::OrbitKind{Tetrahedron,:s1111}, p) = _smallest(p, Val(3))

_points(::OrbitKind{Tetrahedron,:plain}, ::Type{P}, a::T, b::T, c::T) where {T,P} = SVector{1,P}((P(a,b,c,T(1)-a-b-c),))
_params(::OrbitKind{Tetrahedron,:plain}, p) = (p[1],p[2],p[3])


# --- Hexahedron: Cartesian coordinates -------------------------------------------------
_points(::OrbitKind{Hexahedron,:zero3}, ::Type{P}) where {P} = SVector{1,P}((P(0,0,0),))
_params(::OrbitKind{Hexahedron,:zero3}, p) = ()

_points(::OrbitKind{Hexahedron,:symm_r00}, ::Type{P}, a::T) where {T,P} = SVector{6,P}(
  P(a,0,0),
  P(-a,0,0),
  P(0,a,0),
  P(0,-a,0),
  P(0,0,a),
  P(0,0,-a))
_params(::OrbitKind{Hexahedron,:symm_r00}, p) = (maximum(abs.(p)),)

_points(::OrbitKind{Hexahedron,:symm_rrr}, ::Type{P}, a::T) where {T,P} = SVector{8,P}(
  P(a,a,a),
  P(-a,a,a),
  P(a,-a,a),
  P(a,a,-a),
  P(-a,-a,a),
  P(-a,a,-a),
  P(a,-a,-a),
  P(-a,-a,-a))
_params(::OrbitKind{Hexahedron,:symm_rrr}, p) = (sum(abs.(p))/3,)

_points(::OrbitKind{Hexahedron,:symm_rr0}, ::Type{P}, a::T) where {T,P} = SVector{12,P}(
  P(a,a,0),
  P(a,0,a),
  P(0,a,a),
  P(a,-a,0),
  P(a,0,-a),
  P(0,a,-a),
  P(-a,a,0),
  P(-a,0,a),
  P(0,-a,a),
  P(-a,-a,0),
  P(-a,0,-a),
  P(0,-a,-a))
_params(::OrbitKind{Hexahedron,:symm_rr0}, p) = let q = sort(abs.(p)); ((q[2]+q[3])/2,) end

_points(::OrbitKind{Hexahedron,:symm_rs0}, ::Type{P}, a::T, b::T) where {T,P} = SVector{24,P}(
  P(a,b,0),
  P(a,0,b),
  P(b,a,0),
  P(b,0,a),
  P(0,a,b),
  P(0,b,a),
  P(-a,b,0),
  P(-a,0,b),
  P(b,-a,0),
  P(b,0,-a),
  P(0,-a,b),
  P(0,b,-a),
  P(a,-b,0),
  P(a,0,-b),
  P(-b,a,0),
  P(-b,0,a),
  P(0,a,-b),
  P(0,-b,a),
  P(-a,-b,0),
  P(-a,0,-b),
  P(-b,-a,0),
  P(-b,0,-a),
  P(0,-a,-b),
  P(0,-b,-a))
_params(::OrbitKind{Hexahedron,:symm_rs0}, p) = let q = sort(abs.(p)); (q[2],q[3]) end

_points(::OrbitKind{Hexahedron,:symm_rrs}, ::Type{P}, a::T, b::T) where {T,P} = SVector{24,P}(
  P(a,a,b),
  P(a,b,a),
  P(b,a,a),
  P(-a,a,b),
  P(-a,b,a),
  P(a,-a,b),
  P(b,-a,a),
  P(a,b,-a),
  P(b,a,-a),
  P(-a,-a,b),
  P(-a,b,-a),
  P(b,-a,-a),
  P(-a,a,-b),
  P(-a,-b,a),
  P(a,-a,-b),
  P(-b,-a,a),
  P(a,-b,-a),
  P(-b,a,-a),
  P(a,a,-b),
  P(a,-b,a),
  P(-b,a,a),
  P(-a,-a,-b),
  P(-a,-b,-a),
  P(-b,-a,-a))
_params(::OrbitKind{Hexahedron,:symm_rrs}, p) = let (a, rest) = _pair(abs.(p)); (a, rest[1]) end

_points(::OrbitKind{Hexahedron,:symm_rst}, ::Type{P}, a::T, b::T, c::T) where {T,P} = SVector{48,P}(
  P(a,b,c),
  P(a,c,b),
  P(b,a,c),
  P(b,c,a),
  P(c,a,b),
  P(c,b,a),
  P(-a,b,c),
  P(-a,c,b),
  P(b,-a,c),
  P(b,c,-a),
  P(c,-a,b),
  P(c,b,-a),
  P(a,-b,c),
  P(a,c,-b),
  P(-b,a,c),
  P(-b,c,a),
  P(c,a,-b),
  P(c,-b,a),
  P(a,b,-c),
  P(a,-c,b),
  P(b,a,-c),
  P(b,-c,a),
  P(-c,a,b),
  P(-c,b,a),
  P(-a,-b,c),
  P(-a,c,-b),
  P(-b,-a,c),
  P(-b,c,-a),
  P(c,-a,-b),
  P(c,-b,-a),
  P(-a,b,-c),
  P(-a,-c,b),
  P(b,-a,-c),
  P(b,-c,-a),
  P(-c,-a,b),
  P(-c,b,-a),
  P(a,-b,-c),
  P(a,-c,-b),
  P(-b,a,-c),
  P(-b,-c,a),
  P(-c,a,-b),
  P(-c,-b,a),
  P(-a,-b,-c),
  P(-a,-c,-b),
  P(-b,-a,-c),
  P(-b,-c,-a),
  P(-c,-a,-b),
  P(-c,-b,-a))
_params(::OrbitKind{Hexahedron,:symm_rst}, p) = Tuple(sort(abs.(p)))

_points(::OrbitKind{Hexahedron,:plain}, ::Type{P}, a::T, b::T, c::T) where {T,P} = SVector{1,P}((P(a,b,c),))
_params(::OrbitKind{Hexahedron,:plain}, p) = (p[1],p[2],p[3])


# --- Prism: barycentric coordinates of the triangle and the axial coordinate -----------
_points(::OrbitKind{Prism,:s3}, ::Type{P}) where {P} = SVector{1,P}((P(1//3,1//3,1//3,0),))
_params(::OrbitKind{Prism,:s3}, p) = ()

_points(::OrbitKind{Prism,:s3_pm}, ::Type{P}, c::T) where {T,P} = SVector{2,P}(
  P(1//3,1//3,1//3,c),
  P(1//3,1//3,1//3,-c))
_params(::OrbitKind{Prism,:s3_pm}, p) = (abs(p[4]),)

_points(::OrbitKind{Prism,:s21}, ::Type{P}, a::T) where {T,P} = SVector{3,P}(
  P(a,a,T(1)-2*a,0),
  P(a,T(1)-2*a,a,0),
  P(T(1)-2*a,a,a,0))
_params(::OrbitKind{Prism,:s21}, p) = (_pair(_triangle(p))[1],)

_points(::OrbitKind{Prism,:s21_pm}, ::Type{P}, a::T, c::T) where {T,P} = SVector{6,P}(
  P(a,a,T(1)-2*a,c),
  P(a,T(1)-2*a,a,c),
  P(T(1)-2*a,a,a,c),
  P(a,a,T(1)-2*a,-c),
  P(a,T(1)-2*a,a,-c),
  P(T(1)-2*a,a,a,-c))
_params(::OrbitKind{Prism,:s21_pm}, p) = (_pair(_triangle(p))[1],abs(p[4]))

_points(::OrbitKind{Prism,:s111}, ::Type{P}, a::T, b::T) where {T,P} = SVector{6,P}(
  P(a,b,T(1)-a-b,0),
  P(a,T(1)-a-b,b,0),
  P(T(1)-a-b,a,b,0),
  P(b,a,T(1)-a-b,0),
  P(b,T(1)-a-b,a,0),
  P(T(1)-a-b,b,a,0))
_params(::OrbitKind{Prism,:s111}, p) = _smallest(_triangle(p), Val(2))

_points(::OrbitKind{Prism,:s111_pm}, ::Type{P}, a::T, b::T, c::T) where {T,P} = SVector{12,P}(
  P(a,b,T(1)-a-b,c),
  P(a,T(1)-a-b,b,c),
  P(T(1)-a-b,a,b,c),
  P(b,a,T(1)-a-b,c),
  P(b,T(1)-a-b,a,c),
  P(T(1)-a-b,b,a,c),
  P(a,b,T(1)-a-b,-c),
  P(a,T(1)-a-b,b,-c),
  P(T(1)-a-b,a,b,-c),
  P(b,a,T(1)-a-b,-c),
  P(b,T(1)-a-b,a,-c),
  P(T(1)-a-b,b,a,-c))
_params(::OrbitKind{Prism,:s111_pm}, p) = (_smallest(_triangle(p), Val(2))...,abs(p[4]))

_points(::OrbitKind{Prism,:plain}, ::Type{P}, a::T, b::T, c::T) where {T,P} = SVector{1,P}((P(a,b,T(1)-a-b,c),))
_params(::OrbitKind{Prism,:plain}, p) = (p[1],p[2],p[4])


# --- Pyramid: Cartesian coordinates ----------------------------------------------------
_points(::OrbitKind{Pyramid,:zero2_z}, ::Type{P}, c::T) where {T,P} = SVector{1,P}((P(0,0,c),))
_params(::OrbitKind{Pyramid,:zero2_z}, p) = (p[3],)

_points(::OrbitKind{Pyramid,:d4_a0_z}, ::Type{P}, a::T, c::T) where {T,P} = SVector{4,P}(
  P(a,0,c),
  P(-a,0,c),
  P(0,a,c),
  P(0,-a,c))
_params(::OrbitKind{Pyramid,:d4_a0_z}, p) = (max(abs(p[1]),abs(p[2])),p[3])

_points(::OrbitKind{Pyramid,:d4_aa_z}, ::Type{P}, a::T, c::T) where {T,P} = SVector{4,P}(
  P(a,a,c),
  P(-a,a,c),
  P(a,-a,c),
  P(-a,-a,c))
_params(::OrbitKind{Pyramid,:d4_aa_z}, p) = ((abs(p[1])+abs(p[2]))/2,p[3])

_points(::OrbitKind{Pyramid,:d4_ab_z}, ::Type{P}, a::T, b::T, c::T) where {T,P} = SVector{8,P}(
  P(a,b,c),
  P(b,a,c),
  P(-a,b,c),
  P(b,-a,c),
  P(a,-b,c),
  P(-b,a,c),
  P(-a,-b,c),
  P(-b,-a,c))
_params(::OrbitKind{Pyramid,:d4_ab_z}, p) = (minmax(abs(p[1]),abs(p[2]))...,p[3])

_points(::OrbitKind{Pyramid,:plain}, ::Type{P}, a::T, b::T, c::T) where {T,P} = SVector{1,P}((P(a,b,c),))
_params(::OrbitKind{Pyramid,:plain}, p) = (p[1],p[2],p[3])
