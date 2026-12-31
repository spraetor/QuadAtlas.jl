# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    getWeights([T,] domain::AbstractDomain, degree::Integer, points::AbstractVector; basis)
    getWeights([T,] ref::ReferenceElement, degree::Integer, points::AbstractVector; basis)

Compute the weights of a quadrature rule with the given `points` in the reference element `ref`,
by default the canonical one of the `domain`. All polynomials up to `degree` are integrated
exactly over `ref`. If this is not possible, the error is minimized in the least-squares sense.
The computation uses the number type `T`, by default the element type of the points.

The keyword `basis` is the [`AbstractPolySet`](@ref) used for the moment equations, either a type or
a basis on the domain with this degree. It has no influence on the weights of an exact rule, except
for rounding errors.
"""
function getWeights(::Type{T}, ref::ReferenceElement, degree::Integer, points::AbstractVector; basis=DEFAULT_BASIS) where {T<:Real}
  B = _basis(basis, T, domain(ref), degree)
  F = _to_canonical(ref, T)
  weights = Matrix{T}(evaluate(B, map(F, points))) \ Vector{T}(moments(B))
  return weights ./ volumeFactor(F)
end

getWeights(::Type{T}, domain::AbstractDomain, degree::Integer, points::AbstractVector; kwargs...) where {T<:Real} =
  getWeights(T, ReferenceElement(domain), degree, points; kwargs...)
getWeights(domain::AbstractDomain, degree::Integer, points::AbstractVector; kwargs...) =
  getWeights(ReferenceElement(domain), degree, points; kwargs...)
getWeights(ref::ReferenceElement, degree::Integer, points::AbstractVector{P}; kwargs...) where {P<:AbstractVector} =
  getWeights(eltype(P), ref, degree, points; kwargs...)


"""
    getOrbitWeights(cqr::CompactQuadratureRule; basis)

Compute one weight per symmetry orbit, such that all polynomials up to the degree of the
rule are integrated exactly on the canonical reference element. If this is not possible,
the error is minimized in the least-squares sense. Weights that are stored in the rule are
not used.

The keyword `basis` is described in [`getWeights`](@ref). Compared to this function, the computation is faster and more stable, since the points
of an orbit have the same weight.
"""
function getOrbitWeights(cqr::CompactQuadratureRule{Ω,T}; basis=DEFAULT_BASIS) where {Ω<:AbstractDomain,T<:Real}
  B = _basis(basis, T, cqr.domain, cqr.degree)
  return orbit_moments(B, eachorbit(cqr)) \ moments(B)
end

"""
    getCompactWeights(cqr::CompactQuadratureRule; basis)

Compute one weight per symmetry orbit as in [`getOrbitWeights`](@ref), but in the scaling used
by compact rules, see [`UnitMeasureWeights`](@ref). Use [`withWeights`](@ref) to store them in
the rule.
"""
getCompactWeights(cqr::CompactQuadratureRule; kwargs...) =
  map(w -> encodeWeight(COMPACT_WEIGHTS, cqr.domain, w), getOrbitWeights(cqr; kwargs...))
