# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    integrate(f::Function, qr::QuadratureRule)

Compute the integral ∫f(x)dx over a domain `Ω=domain(qr)` using a quadrature rule.
"""
function integrate(f::Function, qr::QuadratureRule)
  _check_rule(qr)
  sum(f.(qr.points) .* qr.weights)
end
