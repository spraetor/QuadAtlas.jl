# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The moment equations of a quadrature rule are `A * w = b` with the weights `w`, the integrals
# `b = moments(basis)` of the basis functions, and one column of `A` for each weight:
# - `evaluate(basis, points)`: one weight for each point
# - `orbit_moments(basis, orbits)`: one weight for each orbit, shared by all its points

"""
    orbit_moments(basis::AbstractPolySet, block::OrbitBlock)
    orbit_moments(basis::AbstractPolySet, blocks::AbstractVector{<:OrbitBlock})

The sum of the values of each basis function over the points of an orbit. For several orbits, the
result is a matrix with one column for each orbit.
"""
function orbit_moments(basis::AbstractPolySet, block::OrbitBlock{<:OrbitKind{Ω}}) where {Ω}
  return vec(sum(evaluate(basis, map(ξ -> cartesianCoordinates(Ω(), ξ), expand(block))); dims=2))
end

orbit_moments(basis::AbstractPolySet, blocks::AbstractVector{<:OrbitBlock}) =
  reduce(hcat, [orbit_moments(basis, block) for block in blocks])
