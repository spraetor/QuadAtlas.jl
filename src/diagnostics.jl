# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using LinearAlgebra: lu, issuccess

"""
    boundaryMargin(qr::QuadratureRule)
    boundaryMargin(ref::ReferenceElement, x::AbstractVector)

The distance of the point `x`, or of the closest point of the rule, to the boundary of the reference
element. It is positive inside, zero on the boundary and negative outside of the domain.

The distance is measured in the canonical reference element, in the same way as the tolerance of
[`checkInside`](@ref): it is the smallest barycentric coordinate in a simplex and in the triangle of
a prism, and the distance in the direction of the Cartesian axes otherwise. So it does not depend on
`ref`.
"""
boundaryMargin(ref::ReferenceElement, x::AbstractVector{T}) where {T<:Real} = _margin(domain(ref), _to_canonical(ref, T)(x))

function boundaryMargin(qr::QuadratureRule)
  to_canonical = _to_canonical(qr.ref, eltype(eltype(qr.points)))
  return minimum(x -> _margin(domain(qr), to_canonical(x)), qr.points)
end

"""
    efficiency(qr::QuadratureRule)

The number of polynomials that are integrated exactly, divided by the number of unknowns: with the
dimension `d`, the degree `p` and `n` points this is `binomial(p+d, d) / (n*(d+1))`. The polynomials
are those up to the total degree `p` on all domains. A Gauss rule on the line has the efficiency 1.
"""
efficiency(qr::QuadratureRule) = (d = dimension(domain(qr)); binomial(qr.degree + d, d) / (length(qr) * (d + 1)))

"""
    diagnostics(qr::QuadratureRule)

Properties of a rule that are not stored in the rule files, as a named tuple:

- `accuracy`: the error of the rule, see [`quadratureAccuracy`](@ref)
- `min_weight`, `max_weight`: the smallest and the largest weight, divided by the volume of the
  reference element
- `margin`: the distance of the points to the boundary, see [`boundaryMargin`](@ref)
- `efficiency`: see [`efficiency`](@ref)
- `symmetry`: the largest deviation from full symmetry, see [`symmetryResidual`](@ref). It is `nothing`
  on prisms and pyramids

The values do not depend on the reference element of the rule. See [`lebesgueConstant`](@ref) for rules
whose points are used for interpolation.

# Example
```julia
record, rule = readRule("rules/compact/WV15/triangle/5-7.yml")
diagnostics(expand(rule)).margin   # 0.10
```
"""
function diagnostics(qr::QuadratureRule)
  min_weight, max_weight = extrema(qr.weights) ./ volume(qr.ref)
  return (accuracy = quadratureAccuracy(qr), min_weight = min_weight, max_weight = max_weight,
          margin = boundaryMargin(qr), efficiency = efficiency(qr), symmetry = symmetryResidual(qr))
end

"""
    lebesgueConstant(qr::QuadratureRule; n)

An estimate of the Lebesgue constant of the points of a rule on a simplex: the maximum of
`∑ⱼ |ℓⱼ(x)|`, where `ℓⱼ` are the Lagrange polynomials of the points. The interpolation error is at most
`1 + Λ` times the error of the best approximation.

The polynomials have the total degree `k` for which their dimension is the number of points. This is
usually not the degree of the rule. The result is `nothing` if there is no such `k` or if the domain is
not a simplex, and `Inf` if the interpolation is not unique.

The maximum is taken over a uniform lattice with `n` intervals on each edge, by default `6(k+1)`, so
the result is not larger than the exact value.
"""
function lebesgueConstant(qr::QuadratureRule{Ω,T}; n::Union{Nothing,Integer}=nothing) where {Ω,T}
  Ω <: Union{Line,Triangle,Tetrahedron} || return nothing
  d = dimension(Ω)
  k = findfirst(k -> binomial(k + d, d) >= length(qr), 0:length(qr)) - 1
  binomial(k + d, d) == length(qr) || return nothing

  qr = canonical(qr)
  basis = ModalPolySet(T, domain(qr), k)
  factorization = lu(evaluate(basis, qr.points); check=false)
  U = factorization.U
  pivots = [abs(U[i, i]) for i in axes(U, 1)]
  issuccess(factorization) && minimum(pivots) > 100 * eps(T) * maximum(pivots) || return T(Inf)

  m = something(n, 6 * (k + 1))
  vertices = qr.ref.coordinates
  largest = zero(T)
  for I in Iterators.product(ntuple(_ -> 0:m, d)...)
    sum(I) <= m || continue
    x = (vertices[1] * (m - sum(I)) + sum(vertices[i+1] * I[i] for i in 1:d)) / T(m)
    largest = max(largest, sum(abs, factorization \ evaluate(basis, x)))
  end
  return largest
end
