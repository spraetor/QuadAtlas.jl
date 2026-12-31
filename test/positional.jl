# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# A compact rule given like in the rule files: the number of orbits of each kind, the
# parameters of all orbits, and optionally the weights.
function positional_rule(Ω, degree, orbits, positions, weights=nothing)
  T = eltype(positions)
  CompactQuadratureRule(Ω, degree, QuadAtlas._read_legacy_orbits(T, Ω, orbits, positions, weights))
end
