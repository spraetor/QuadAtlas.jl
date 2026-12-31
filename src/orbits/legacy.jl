# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The positional orbit format of the rule files (version 1).
#
# A file lists the number of orbits of each kind in the fixed order `legacyOrbitKinds`, and
# the parameters of all orbits in this order. The list may be shorter than the number of
# kinds: files written before the triangle kinds after `s111` were added have fewer entries.
#
# In these files, the kind `plain` of the triangle is stored with all three barycentric
# coordinates. They do not sum up to one exactly. The catalog uses two parameters.
#
# The weights in these files are scaled as in `LegacyCompactWeights`, not as in the compact rules.

"""
    legacyOrbitKinds(domain::AbstractDomain)

The orbit kinds of `domain` in the order in which rule files of version 1 count them. The
order is fixed: kinds that are added to the [`orbitCatalog`](@ref) later cannot be stored
in these files. The kinds are always the first ones in the catalog.
"""
legacyOrbitKinds(Ω::AbstractDomain) = Base.front(orbitCatalog(Ω))   # without `plain`
legacyOrbitKinds(Ω::Union{Point,Triangle,Hexahedron}) = orbitCatalog(Ω)

# Convert the parameters of one orbit. The point must not move, so its Cartesian
# coordinates are computed from the stored numbers, instead of normalizing their sum.
_legacy_nparams(kind::OrbitKind) = nparams(kind)
_from_legacy(::OrbitKind, p::AbstractVector) = p

_legacy_nparams(::OrbitKind{Triangle,:plain}) = 3
function _from_legacy(::OrbitKind{Triangle,:plain}, p::AbstractVector{T}) where {T}
  x = cartesianCoordinates(Triangle(), SVector{3,T}(p))
  λ = orbitCoordinates(Triangle(), x)
  return (λ[1], λ[2])
end

# The orbits given by the arrays of a rule file: the number of orbits of each kind, the
# parameters of all orbits, and the weights of all orbits or `nothing`. The weights of the result
# are scaled as in compact rules.
function _read_legacy_orbits(::Type{T}, Ω::AbstractDomain, orbits::AbstractVector{<:Integer},
                             positions::AbstractVector, weights::Union{AbstractVector,Nothing}=nothing) where {T<:Real}
  kinds = legacyOrbitKinds(Ω)
  length(orbits) <= length(kinds) ||
    throw(ArgumentError("There are $(length(kinds)) orbit kinds on the domain $(typeof(Ω)), got $(length(orbits)) numbers of orbits."))
  nposition = sum(n * _legacy_nparams(kind) for (n, kind) in zip(orbits, kinds); init=0)
  nposition == length(positions) ||
    throw(DimensionMismatch("The orbits have $(nposition) parameters, got $(length(positions))."))
  isnothing(weights) || length(weights) == sum(orbits) ||
    throw(DimensionMismatch("There are $(sum(orbits)) orbits, got $(length(weights)) weights."))

  blocks = OrbitBlocks{typeof(Ω),T}()
  j = 1
  for (count, kind) in zip(orbits, kinds), _ in 1:count
    n = _legacy_nparams(kind)
    params = _from_legacy(kind, T[_parse(T, p) for p in view(positions, j:j+n-1)])
    weight = isnothing(weights) ? nothing : _convert_weight(LegacyCompactWeights(), COMPACT_WEIGHTS, Ω, _parse(T, weights[length(blocks)+1]))
    push!(blocks, OrbitBlock(T, kind, params, weight))
    j += n
  end
  return blocks
end
