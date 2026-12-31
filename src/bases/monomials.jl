# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    MonomialPolySet([T,] domain::AbstractDomain, degree::Integer)

The basis of all monomials `s₁^a * s₂^b * s₃^c` up to the total `degree`, see
[`AbstractPolySet`](@ref). The coordinates are `sᵢ = (1+xᵢ)/2`, except for the horizontal coordinates
of a pyramid, where `sᵢ = xᵢ`.

The integrals are computed exactly, independently of the other bases. Use this basis to check them,
or for rules of low degree: the moment equations are ill-conditioned for high degrees.
"""
struct MonomialPolySet{Ω<:AbstractDomain,T<:Real} <: AbstractPolySet
  domain::Ω
  degree::Int
  exponents::Vector{NTuple{3,Int}}
  integrals::Vector{T}
end

function MonomialPolySet(::Type{T}, domain::Ω, degree::Integer) where {T<:Real,Ω<:AbstractDomain}
  degree >= 0 || throw(ArgumentError("The degree must not be negative, got $degree."))
  exponents = _modes(domain, Int(degree))
  return MonomialPolySet{Ω,T}(domain, Int(degree), exponents, T[_integral(domain, e...) for e in exponents])
end

MonomialPolySet(domain::AbstractDomain, degree::Integer) = MonomialPolySet(Float64, domain, degree)

domain(B::MonomialPolySet) = B.domain
degree(B::MonomialPolySet) = B.degree
ctype(::MonomialPolySet{Ω,T}) where {Ω,T} = T
Base.length(B::MonomialPolySet) = length(B.exponents)
moments(B::MonomialPolySet) = B.integrals

function evaluate!(values::AbstractVector, B::MonomialPolySet, x::AbstractVector)
  length(values) == length(B) || throw(DimensionMismatch("The basis has $(length(B)) functions, got $(length(values)) values."))
  s = _monomial_coordinates(B.domain, x)
  for (i, e) in enumerate(B.exponents)
    values[i] = prod(s[k]^e[k] for k in eachindex(s); init=one(eltype(values)))
  end
  return values
end

_monomial_coordinates(::AbstractDomain, x) = map(xᵢ -> (1 + xᵢ)/2, x)
_monomial_coordinates(::Pyramid, x) = [x[1], x[2], (1 + x[3])/2]

# The exact integral of s₁^a * s₂^b * s₃^c over the canonical reference element
function _integral(Ω::AbstractSimplex, exponents...)
  d = dimension(Ω)
  factorials = prod(factorial(big(e)) for e in exponents)
  return volume(ReferenceElement(Ω)) * factorial(big(d)) * factorials // factorial(big(d + sum(exponents)))
end
_integral(Ω::AbstractCube, exponents...) = volume(ReferenceElement(Ω)) // prod(e + 1 for e in exponents)
_integral(::Prism, a, b, c) = 2 * _integral(Triangle(), a, b, 0) // (c + 1)
_integral(::Pyramid, a, b, c) = isodd(a) || isodd(b) ? 0//1 :
  8 * factorial(big(c)) * factorial(big(a+b+2)) // ((a+1) * (b+1) * factorial(big(a+b+c+3)))
