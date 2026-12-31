# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The product of the Gauss-Jacobi and the Gauss-Legendre rule with 2 points, mapped to the triangle: a
# rule of degree 3 with 4 points. It is not symmetric.
function conical_rule(::Type{T}) where {T}
  plain = orbitKind(Triangle(), :plain)
  blocks = [OrbitBlock(plain, (x, (1 - x) * (1 + t / sqrt(T(3))) / 2), (9 - s * sqrt(T(6))) / 36)
    for (s, x) in ((1, (4 + sqrt(T(6))) / 10), (-1, (4 - sqrt(T(6))) / 10)) for t in (1, -1)]
  return CompactQuadratureRule(Triangle(), 3, blocks)
end
