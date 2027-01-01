# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using Printf

# Helpers for the rule overview (`_format_*`, ...) are defined in
# docs/generate_rule_overview.jl, which is included by generate_rule_overview.jl.

# The text of a number in the output, with `precision` digits after the decimal point
_output_number(x::Real, precision::Integer) = @sprintf("%0.*e", precision, x)

# The rule with the numbers that are written to the output
function _output_rule(qr::QuadratureRule{Ω}, precision::Integer) where {Ω}
  number(x) = parse(BigFloat, _output_number(x, precision))
  points = [map(number, x) for x in qr.points]
  return QuadratureRule{Ω,BigFloat,eltype(points)}(qr.ref, qr.degree, points, BigFloat[number(w) for w in qr.weights])
end

# The fields of a rule for a template, with the points and weights on its own reference element. The
# accuracy and the properties are those of the rounded numbers.
function _template_data(qr::QuadratureRule, precision::Integer)
  output = _output_rule(qr, precision)
  properties = String[string(property) for property in getProperties(output)]
  # "symmetric" (invariant under all renumberings of the vertices) or "asymmetric"; nothing for
  # prisms and pyramids
  symmetric = isFullySymmetric(output; tol=max(1e-10, 10.0^(1 - precision)))   # up to the rounding
  isnothing(symmetric) || push!(properties, symmetric ? "symmetric" : "asymmetric")
  return Dict{String,Any}(
    "symmetric" => isnothing(symmetric) ? "unknown" : string(symmetric),
    "npoints" => length(qr),
    "region" => region(domain(qr)),
    "dim" => dimension(qr),
    "degree" => qr.degree,
    "quality" => string(getQuality(output)),
    "accuracy" => _output_number(quadratureAccuracy(output), precision),
    "properties" => properties,
    "coordinates" => [String[_output_number(xᵢ, precision) for xᵢ in x] for x in qr.points],
    "weights" => String[_output_number(w, precision) for w in qr.weights])
end
