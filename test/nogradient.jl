# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas: AbstractPolySet

# A modal basis without derivatives, so finite differences are used
struct NoGradient{B<:AbstractPolySet} <: AbstractPolySet
  basis::B
end
QuadAtlas.domain(b::NoGradient) = domain(b.basis)
QuadAtlas.degree(b::NoGradient) = QuadAtlas.degree(b.basis)
QuadAtlas.ctype(b::NoGradient) = ctype(b.basis)
QuadAtlas.moments(b::NoGradient) = QuadAtlas.moments(b.basis)
QuadAtlas.evaluate!(values::AbstractVector, b::NoGradient, x::AbstractVector) = QuadAtlas.evaluate!(values, b.basis, x)
Base.length(b::NoGradient) = length(b.basis)
