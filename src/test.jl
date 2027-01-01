# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using LinearAlgebra: norm

function testWeights(qr::QuadratureRule{Ω,T,P}; tol::Real = sqrt(eps(T))) where {Ω,T,P}
  isapprox(sum(qr.weights), T(volume(qr.ref)), atol=tol)
end

"""
    quadratureAccuracy(qr::QuadratureRule; metric=:maxabs, basis)

The error of the rule for all polynomials up to its degree. It is computed from the errors `eᵢ` of
the integrals of the basis functions `φᵢ` of `basis`, see [`getWeights`](@ref), on the canonical
reference element with the volume `V`. The `metric` is one of

- `:maxabs`: the largest error `|eᵢ|/√V`
- `:l2`: the Euclidean norm of all `eᵢ/√V`
- `:scaled`: the largest error `|eᵢ|/√V`, divided by `max(1, ∑ⱼ |wⱼ φᵢ(xⱼ)|/√V)`. This is the error
  relative to the size of the sum, and is independent of the size of the basis functions.

The value does not depend on the reference element of the rule. With the default basis
[`ModalPolySet`](@ref), which is orthonormal, `:l2` is the largest error of the mean value of a
polynomial whose square has the mean value one. The value of `:maxabs` is not larger, and for an
exact rule it is a small multiple of `eps(T)`.
"""
function quadratureAccuracy(qr::QuadratureRule{Ω,T}; metric::Symbol=:maxabs, basis=DEFAULT_BASIS) where {Ω,T}
  metric in (:maxabs, :l2, :scaled) || throw(ArgumentError("Unknown metric :$metric. Use one of :maxabs, :l2, :scaled."))
  _check_rule(qr)
  qr = canonical(qr)
  B = _basis(basis, T, domain(qr), qr.degree)
  scale = sqrt(T(volume(qr.ref)))
  # The sums of the terms `wⱼ φᵢ(xⱼ)` for each basis function. The matrix of all terms can need several GB, so use blocks of points.
  total, total_abs = zeros(T, length(B)), zeros(T, length(B))
  for block in Iterators.partition(eachindex(qr.points), 64)
    terms = evaluate(B, qr.points[block]) .* transpose(qr.weights[block] ./ scale)
    total .+= vec(sum(terms; dims=2))
    metric == :scaled && (total_abs .+= vec(sum(abs, terms; dims=2)))
  end
  errors = abs.(total .- moments(B) ./ scale)
  metric == :l2 && return norm(errors)
  if metric == :scaled
    errors ./= max.(one(T), total_abs)
  end
  return maximum(errors)
end

"""
    testQuadratureRule(qr::QuadratureRule; tol=sqrt(eps(T)), metric=:maxabs, basis)

Whether the [`quadratureAccuracy`](@ref) of the rule is smaller than `tol`.
"""
testQuadratureRule(qr::QuadratureRule{Ω,T}; tol::Real=sqrt(eps(T)), kwargs...) where {Ω,T} =
  quadratureAccuracy(qr; kwargs...) < tol
