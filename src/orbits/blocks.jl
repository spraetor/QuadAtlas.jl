# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    OrbitBlock(kind::OrbitKind, params, weight=nothing)
    OrbitBlock(::Type{T}, kind::OrbitKind, params, weight=nothing)

One symmetry orbit of a quadrature rule: its `kind`, its parameters `params`, and the
`weight` of each of its points, or `nothing` if the weight is not known. The number type `T`
of the parameters and the weight is derived from their values, if it is not given.

Use [`expand`](@ref) to get the points of the orbit.
"""
struct OrbitBlock{K<:OrbitKind,T<:Real,N}
  kind::K
  params::NTuple{N,T}
  weight::Union{T,Nothing}

  function OrbitBlock(::Type{T}, kind::K, params, weight=nothing) where {T<:Real,Ω,name,N,K<:OrbitKind{Ω,name,N}}
    length(params) == N ||
      throw(DimensionMismatch("$(kind) has $(N) parameters, got $(length(params))"))
    new{K,T,N}(kind, ntuple(i -> T(params[i]), Val(N)), isnothing(weight) ? nothing : T(weight))
  end
end

function OrbitBlock(kind::OrbitKind, params, weight=nothing)
  types = (map(typeof, Tuple(params))..., (isnothing(weight) ? () : (typeof(weight),))...)
  T = isempty(types) ? Float64 : float(promote_type(types...))
  return OrbitBlock(T, kind, params, weight)
end

# The type of a vector of orbits of different kinds.
const OrbitBlocks{Ω,T} = Vector{OrbitBlock{<:OrbitKind{Ω},T}}

ctype(::OrbitBlock{K,T}) where {K,T} = T
multiplicity(block::OrbitBlock) = multiplicity(block.kind)
nparams(block::OrbitBlock) = nparams(block.kind)

Base.:(==)(a::OrbitBlock, b::OrbitBlock) =
  a.kind === b.kind && a.params == b.params && a.weight == b.weight
Base.hash(b::OrbitBlock, h::UInt) = hash(b.kind, hash(b.params, hash(b.weight, h)))

Base.show(io::IO, b::OrbitBlock) =
  print(io, "OrbitBlock(:", orbitName(b.kind), ", ", b.params, ", ", b.weight, ")")

"""
    expand(block::OrbitBlock)

The points of the orbit, see [`expand(::OrbitKind, ::AbstractVector)`](@ref).
"""
expand(block::OrbitBlock{K,T}) where {K,T} = expand(T, block.kind, block.params)

# The same orbit with the parameters taken from `p`, starting at index `j`.
_with_params(kind::OrbitKind, p::AbstractVector{T}, j::Integer) where {T<:Real} =
  OrbitBlock(T, kind, ntuple(i -> p[j+i-1], Val(nparams(kind))))

# Append the points of an orbit in Cartesian coordinates. This is a separate function, so
# that it is compiled for the kind of the orbit.
function _append_points!(points, block::OrbitBlock{<:OrbitKind{Ω}}) where {Ω}
  for ξ in expand(block)
    push!(points, cartesianCoordinates(Ω(), ξ))
  end
  return points
end
