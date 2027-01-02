# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using StaticArrays: SVector

"""
    QuadratureRule{Ω,T,Point}

A `QuadratureRule` on a given domain Ω is a collection of points {xᵢ} in the associated
reference element and weights {wᵢ}, such that for a given polynomial p the quadrature
formula ∑ᵢ p(xᵢ) wᵢ = ∫p(x) dΩ is exact, up to polynomials of a certain degree.

A rule has at least one point, one weight for each point, and finite numbers. The degree is not negative.
Weights can be negative, and points can be outside of the domain. The constructors do not check whether
the rule is exact, see [`testQuadratureRule`](@ref).
"""
struct QuadratureRule{Ω<:AbstractDomain, T<:Real, Point<:AbstractVector{T}}
  ref::ReferenceElement{Ω,T,Point}
  degree::Int
  points::Vector{Point}
  weights::Vector{T}

  function QuadratureRule{Ω,T,Point}(ref::ReferenceElement, degree::Integer, points::AbstractVector, weights::AbstractVector) where {Ω<:AbstractDomain, T<:Real, Point<:AbstractVector{T}}
    qr = new{Ω,T,Point}(ReferenceElement{Ω,T,Point}(ref), degree, points, weights)
    _check_rule(qr)
    _to_canonical(qr.ref, T)   # throws if the reference element is not valid
    return qr
  end
end

# The vectors of a rule can be changed after its construction. So this is also called before a rule is
# used in a way that would hide a wrong length.
function _check_rule(qr::QuadratureRule{Ω}) where {Ω}
  _check_degree(qr.degree)
  isempty(qr.points) && throw(ArgumentError("A quadrature rule needs at least one point."))
  length(qr.points) == length(qr.weights) ||
    throw(DimensionMismatch("There are $(length(qr.points)) points, but $(length(qr.weights)) weights."))
  for (i, x) in enumerate(qr.points)
    length(x) == dimension(Ω) ||
      throw(DimensionMismatch("The point $i has $(length(x)) coordinates, but the dimension of the domain is $(dimension(Ω))."))
    all(isfinite, x) || throw(ArgumentError("The point $i has a coordinate that is not finite: $x."))
  end
  i = findfirst(!isfinite, qr.weights)
  isnothing(i) || throw(ArgumentError("The weight $i is not finite: $(qr.weights[i])."))
  return nothing
end

_check_degree(degree::Integer) = degree >= 0 || throw(ArgumentError("The degree must not be negative, got $degree."))

"""
    QuadratureRule(domain::AbstractDomain, degree::Integer, points::Vector[, weights::Vector])
    QuadratureRule(ref::ReferenceElement, degree::Integer, points::Vector[, weights::Vector])

Construct a new `QuadratureRule` on the reference element `ref`, by default the canonical one of
the `domain`. The weights are computed if they are not given, see [`getWeights`](@ref).
"""
QuadratureRule(ref::ReferenceElement{Ω}, degree::Integer, points::Vector{P}, weights::Vector{T}) where {Ω<:AbstractDomain, P<:AbstractVector, T<:Real} =
  QuadratureRule{Ω,T,P}(ref, degree, points, weights)

function QuadratureRule(ref::ReferenceElement, degree::Integer, points::Vector{<:AbstractVector})
  _check_degree(degree)
  isempty(points) && throw(ArgumentError("A quadrature rule needs at least one point."))
  return QuadratureRule(ref, degree, points, getWeights(ref, degree, points))
end

QuadratureRule(domain::AbstractDomain, degree::Integer, points::Vector) =
  QuadratureRule(ReferenceElement(domain), degree, points)
QuadratureRule(domain::AbstractDomain, degree::Integer, points::Vector, weights::Vector) =
  QuadratureRule(ReferenceElement(domain), degree, points, weights)

# The type of the coordinates
ctype(::QuadratureRule{Ω,T,P}) where {Ω<:AbstractDomain,T,P} = T
degree(qr::QuadratureRule) = qr.degree

"""
    npoints(rule)

The number of points of a [`QuadratureRule`](@ref), a [`CompactQuadratureRule`](@ref) or a [`RuleInfo`](@ref). For a compact rule, this is the number of points
of the expanded rule. See also [`norbits`](@ref).
"""
npoints(qr::QuadratureRule) = length(qr.points)

# The dimension of the domain the quadrature rule is defined in
dimension(qr::QuadratureRule{Ω}) where {Ω<:AbstractDomain} = dimension(Ω)

# The type of the domain the quadrature rule is defined in
domaintype(::QuadratureRule{Ω}) where {Ω<:AbstractDomain} = Ω
domain(::QuadratureRule{Ω}) where {Ω<:AbstractDomain} = Ω()

"""
    isPositive(qr::QuadratureRule)

Whether all weights are positive.
"""
isPositive(qr::QuadratureRule) = all(>(0), qr.weights)

"""
    isInside(qr::QuadratureRule; tol=boundaryTolerance(T))

Whether all points are strictly inside of the reference element, with a distance of more than `tol` to the
boundary, see [`boundaryTolerance`](@ref) and [`boundaryMargin`](@ref).
"""
isInside(qr::QuadratureRule{Ω,T}; tol::Real=boundaryTolerance(T)) where {Ω,T} = boundaryMargin(qr) > tol

"""
    isPI(qr::QuadratureRule; tol=boundaryTolerance(T))

Whether all weights are positive and all points are strictly inside, see [`isPositive`](@ref) and
[`isInside`](@ref). This is computed from the numbers of the rule. The quality that a rule file states is
the field `quality` of the [`RuleRecord`](@ref).
"""
isPI(qr::QuadratureRule; kwargs...) = isPositive(qr) && isInside(qr; kwargs...)

"""
    QuadratureRule([T,] data::AbstractDict)

Construct a rule from the contents of a YAML file with all points and weights, with the number type `T`
(default `Float64`). Use [`readRule`](@ref) to get the information on the source and status of the
rule, too.
"""
function QuadratureRule(::Type{T}, data::AbstractDict) where {T<:Real}
  rule = last(readRule(T, data))
  rule isa QuadratureRule || throw(ArgumentError("The data contain a compact rule. Use `expand(CompactQuadratureRule(T, data))`."))
  return rule
end

QuadratureRule(data::AbstractDict) = QuadratureRule(Float64, data)

# the length of a quadrature rule is equal to the number of quadrature points
import Base: length
length(qr::QuadratureRule) = length(qr.points)

# Print the quadrature rule
import Base: show
function show(io::IO, qr::QuadratureRule)
  println(io, "{")
  println(io, "  domain = $(domain(qr)), ")
  println(io, "  degree = $(qr.degree), ")
  println(io, "  length = $(length(qr)), ")
  println(io, "  points  = $(qr.points), ")
  println(io, "  weights = $(qr.weights), ")
  println(io, "  props = $(getProperties(qr)), ")
  println(io, "}")
end
