# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    CompactQuadratureRule(domain::AbstractDomain, degree::Integer, orbits::AbstractVector{<:OrbitBlock})

A quadrature rule on `domain` that is given by its symmetry orbits, see [`OrbitBlock`](@ref).
It is exact for all polynomials up to the given `degree`. Use [`expand`](@ref) to get all
points and weights.

A rule has at least one orbit. Either all orbits have a weight or none of them. The weights are scaled as described in
[`UnitMeasureWeights`](@ref). A rule without weights defines only the points; the weights
are computed when it is expanded.

# Example
```jldoctest
julia> s21 = orbitKind(Triangle(), :s21);

julia> cqr = CompactQuadratureRule(Triangle(), 2, [OrbitBlock(s21, (1/6,))]);

julia> length(expand(cqr))
3
```
"""
struct CompactQuadratureRule{Ω<:AbstractDomain, T<:Real}
  domain::Ω
  degree::Int
  orbits::OrbitBlocks{Ω,T}

  function CompactQuadratureRule{Ω,T}(domain::Ω, degree::Integer, orbits::AbstractVector) where {Ω<:AbstractDomain, T<:Real}
    _check_degree(degree)
    isempty(orbits) && throw(ArgumentError("A quadrature rule needs at least one orbit."))
    all(b -> all(isfinite, b.params) && (isnothing(b.weight) || isfinite(b.weight)), orbits) ||
      throw(ArgumentError("The parameters and weights of the orbits must be finite."))
    allequal(isnothing(b.weight) for b in orbits) ||
      throw(ArgumentError("Either all orbits must have a weight or none of them."))
    new{Ω,T}(domain, degree, orbits)
  end
end

function CompactQuadratureRule(domain::Ω, degree::Integer, orbits::AbstractVector{<:OrbitBlock}) where {Ω<:AbstractDomain}
  all(b -> b.kind isa OrbitKind{Ω}, orbits) ||
    throw(ArgumentError("All orbits must be defined on the domain $(Ω)."))
  T = mapreduce(ctype, promote_type, orbits; init=Union{})
  T = T === Union{} ? Float64 : T
  blocks = OrbitBlocks{Ω,T}([_convert_block(T, b) for b in orbits])
  return CompactQuadratureRule{Ω,T}(domain, degree, blocks)
end

_convert_block(::Type{T}, b::OrbitBlock{<:OrbitKind,T}) where {T<:Real} = b
_convert_block(::Type{T}, b::OrbitBlock) where {T<:Real} = OrbitBlock(T, b.kind, b.params, b.weight)

"""
    CompactQuadratureRule(::Type{T}, cqr::CompactQuadratureRule)

Convert the parameters and weights of a rule to the number type `T`.
"""
CompactQuadratureRule(::Type{T}, cqr::CompactQuadratureRule{Ω}) where {T<:Real,Ω} =
  CompactQuadratureRule{Ω,T}(cqr.domain, cqr.degree, OrbitBlocks{Ω,T}([_convert_block(T, b) for b in cqr.orbits]))


"""
    CompactQuadratureRule(::Type{T}, data::AbstractDict)
    CompactQuadratureRule(data::AbstractDict)

Construct a rule from the contents of a YAML rule file, with the number type `T` (default
`Float64`). The fields of a rule file are
- `dim` and `region`: characterizing the domain
- `degree`: the quadrature degree
- `orbits`: the number of symmetry orbits of each kind, see [`legacyOrbitKinds`](@ref)
- `positions`: the parameters of all orbits
- `weights`: (optional) one weight for each orbit

These are the fields in files of version 1. Files of version 2 can be read as well. Use
[`readRule`](@ref) to get the information on the source and status of the rule, too.
"""
function CompactQuadratureRule(::Type{T}, data::AbstractDict) where {T<:Real}
  if haskey(data, "points") || haskey(data, "coordinates")
    throw(ArgumentError("The data contain all points of a rule. Use `compact(QuadratureRule(T, data))`."))
  end
  haskey(data, "schema") && return last(readRule(T, data))
  return _read_v1_rule(T, data)
end

function _read_v1_rule(::Type{T}, data::AbstractDict) where {T<:Real}
  Ω = domain(data["dim"], data["region"])
  if haskey(data, "quality") && !(data["quality"] isa AbstractString)
    error("Expected `quality` to be a single scalar string value.")
  end
  orbits = Int[n for n in data["orbits"]]
  positions = something(data["positions"], [])
  weights = get(data, "weights", nothing)
  blocks = _read_legacy_orbits(T, Ω, orbits, positions, weights)
  return CompactQuadratureRule{typeof(Ω),T}(Ω, Int(data["degree"]), blocks)
end

CompactQuadratureRule(data::AbstractDict) = CompactQuadratureRule(Float64, data)

ctype(::CompactQuadratureRule{Ω,T}) where {Ω<:AbstractDomain,T<:Real} = T
domaintype(::CompactQuadratureRule{Ω,T}) where {Ω<:AbstractDomain,T<:Real} = Ω
domain(cqr::CompactQuadratureRule) = cqr.domain
dimension(cqr::CompactQuadratureRule) = dimension(cqr.domain)
degree(cqr::CompactQuadratureRule) = cqr.degree
npoints(cqr::CompactQuadratureRule) = sum(multiplicity, cqr.orbits)

"""
    norbits(rule)

The number of symmetry orbits of a [`CompactQuadratureRule`](@ref) or a [`RuleInfo`](@ref). It is `missing` for the info of a file that does not have the orbits.

# Example
```jldoctest
julia> rule = CompactQuadratureRule(Triangle(), 2, [OrbitBlock(orbitKind(Triangle(), :s21), (1/6,), 1/3)]);

julia> norbits(rule), npoints(rule), degree(rule), domain(rule), ctype(rule)
(1, 3, 2, Triangle(), Float64)
```
"""
norbits(cqr::CompactQuadratureRule) = length(cqr.orbits)


"""
    eachorbit(cqr::CompactQuadratureRule)

The orbits of a compact rule, as an iterable collection of [`OrbitBlock`](@ref)s. The points
of the expanded rule are in the same order.
"""
eachorbit(cqr::CompactQuadratureRule) = cqr.orbits

"""
    hasWeights(cqr::CompactQuadratureRule)

Return whether the orbits of the rule have weights.
"""
hasWeights(cqr::CompactQuadratureRule) = all(b -> !isnothing(b.weight), eachorbit(cqr))

"""
    orbitWeights(cqr::CompactQuadratureRule)

The vector of the stored weights, one for each orbit. Throws an error if the rule has no
weights, see [`getCompactWeights`](@ref) to compute them.
"""
function orbitWeights(cqr::CompactQuadratureRule{Ω,T}) where {Ω,T}
  hasWeights(cqr) || throw(ArgumentError("The rule has no weights."))
  return T[b.weight for b in eachorbit(cqr)]
end

"""
    orbitParameters(cqr::CompactQuadratureRule)

The vector of the parameters of all orbits, in the order of the orbits.
"""
orbitParameters(cqr::CompactQuadratureRule{Ω,T}) where {Ω,T} = T[p for b in eachorbit(cqr) for p in b.params]

"""
    withWeights(cqr::CompactQuadratureRule, weights::AbstractVector)

The same rule with the given `weights`, one for each orbit, in the scaling of the compact rule,
see [`UnitMeasureWeights`](@ref).
"""
function withWeights(cqr::CompactQuadratureRule{Ω,T}, weights::AbstractVector) where {Ω,T}
  length(weights) == length(eachorbit(cqr)) ||
    throw(DimensionMismatch("The rule has $(length(eachorbit(cqr))) orbits, got $(length(weights)) weights."))
  orbits = OrbitBlocks{Ω,T}([OrbitBlock(T, b.kind, b.params, w) for (b, w) in zip(eachorbit(cqr), weights)])
  return CompactQuadratureRule{Ω,T}(cqr.domain, cqr.degree, orbits)
end

"""
    withoutWeights(cqr::CompactQuadratureRule)

The same rule without weights. They are then computed when the rule is expanded.
"""
withoutWeights(cqr::CompactQuadratureRule{Ω,T}) where {Ω,T} =
  CompactQuadratureRule{Ω,T}(cqr.domain, cqr.degree, _with_parameters(map(b -> b.kind, eachorbit(cqr)), orbitParameters(cqr), Ω))

# Orbits of the given kinds without weights, with the parameters `p` of all orbits.
function _with_parameters(kinds, p::AbstractVector{T}, ::Type{Ω}) where {T<:Real,Ω<:AbstractDomain}
  orbits = OrbitBlocks{Ω,T}()
  j = 1
  for kind in kinds
    push!(orbits, _with_params(kind, p, j))
    j += nparams(kind)
  end
  return orbits
end


"""
    expand(cqr::CompactQuadratureRule)
    expand(cqr::CompactQuadratureRule, ref::ReferenceElement)

Compute all points and weights of the rule on the reference element `ref`, by default the
canonical one. If the rule has no weights, they are computed with [`getOrbitWeights`](@ref).
"""
expand(cqr::CompactQuadratureRule, ref::ReferenceElement) = transform(expand(cqr), ref)

function expand(cqr::CompactQuadratureRule{Ω,T}) where {Ω<:AbstractDomain,T<:Real}
  points = SVector{dimension(Ω),T}[]
  weights = T[]
  orbit_weights = hasWeights(cqr) ?
    T[decodeWeight(COMPACT_WEIGHTS, cqr.domain, w) for w in orbitWeights(cqr)] : getOrbitWeights(cqr)
  for (block, w) in zip(eachorbit(cqr), orbit_weights)
    n = length(points)
    _append_points!(points, block)
    append!(weights, Iterators.repeated(w, length(points) - n))
  end
  return QuadratureRule(cqr.domain, cqr.degree, points, weights)
end


"""
    compact(qr::QuadratureRule; kinds, point_tol, weight_tol)

Find the symmetry orbits of an expanded rule. This is the inverse of
[`expand`](@ref). The keyword arguments are described in [`detectSymmetryOrbits`](@ref). The
result has weights.
"""
function compact(qr::QuadratureRule{Ω}; kwargs...) where {Ω<:AbstractDomain}
  cqr = canonical(qr)
  points = [orbitCoordinates(Ω(), x) for x in cqr.points]
  weights = [encodeWeight(COMPACT_WEIGHTS, Ω(), w) for w in cqr.weights]
  return CompactQuadratureRule(Ω(), qr.degree, detectSymmetryOrbits(Ω(), points; weights, kwargs...))
end
