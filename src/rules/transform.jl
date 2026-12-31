# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    transform(qr::QuadratureRule, ref::ReferenceElement)

Map a quadrature rule to another reference element `ref` of the same domain. The reference
elements must be related by an affine map, see [`frameMap`](@ref). The weights are scaled by the
ratio of the volumes, so that the rule integrates over `ref` with the same degree.
"""
function transform(qr::QuadratureRule{Ω,T,P}, ref::ReferenceElement) where {Ω,T,P}
  _same_frame(T, qr.ref, ref) && return qr
  F = frameMap(T, qr.ref, ref)
  factor = volumeFactor(F)
  return QuadratureRule{Ω,T,P}(ref, qr.degree, P[P(F(x)) for x in qr.points], T[w * factor for w in qr.weights])
end

"""
    canonical(qr::QuadratureRule)

Map a quadrature rule to the canonical reference element of its domain,
`ReferenceElement(domain(qr))`, see [`transform`](@ref).
"""
canonical(qr::QuadratureRule) = transform(qr, ReferenceElement(domain(qr)))
