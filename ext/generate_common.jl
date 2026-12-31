# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using Printf

# Year of publication of a bib entry, or `nothing` if unknown.
function _entry_year(entry)
  year = strip(string(entry.date.year))
  isempty(year) && return nothing
  return tryparse(Int, year)
end

# The earliest year among the original publications of a candidate rule, falling back
# to the year of the reference the coefficients are taken from.
function _attribution_year(candidate)
  original = hasproperty(candidate, :original) ? candidate.original : ()
  years = Int[y for y in (_entry_year(e) for e in original) if !isnothing(y)]
  isempty(years) || return minimum(years)
  reference = hasproperty(candidate, :reference) ? candidate.reference : candidate[2]
  return _entry_year(reference)
end

# The path below the directory of the database, so the order does not depend on the location of the files
_rule_id(path) = join(last(splitpath(path), 3), "/")

"""
    default_chooser(candidate1, candidate2)

Comparison function to rank quadrature rules of the same domain. A rule is preferred if
it has (in this order) a lower degree, fewer points, all points inside, all weights
positive, full symmetry (field `symmetric` of the candidate, see `isFullySymmetric`;
a fully symmetric rule does not depend on the numbering of the element's vertices),
an older original publication (the earliest year among `original`, falling
back to the year of `reference`), and finally a lexicographically smaller file path `<reference>/<domain>/<name>`.
"""
function default_chooser(qr1_entry, qr2_entry)
  qr1, qr2 = qr1_entry[1], qr2_entry[1]
  if qr1.degree != qr2.degree
    return qr1.degree < qr2.degree
  elseif length(qr1) != length(qr2)
    return length(qr1) < length(qr2)
  elseif isInside(qr1) != isInside(qr2)
    return isInside(qr1)
  elseif isPositive(qr1) != isPositive(qr2)
    return isPositive(qr1)
  end

  sym1 = hasproperty(qr1_entry, :symmetric) && qr1_entry.symmetric === true
  sym2 = hasproperty(qr2_entry, :symmetric) && qr2_entry.symmetric === true
  sym1 != sym2 && return sym1

  year1, year2 = _attribution_year(qr1_entry), _attribution_year(qr2_entry)
  if year1 != year2
    isnothing(year1) && return false
    isnothing(year2) && return true
    return year1 < year2
  end

  if hasproperty(qr1_entry, :path) && hasproperty(qr2_entry, :path)
    return _rule_id(qr1_entry.path) < _rule_id(qr2_entry.path)
  end
  return false
end

# Helpers for the rule overview (`_read_rule_file`, `_format_*`, ...) are defined in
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
  symmetric = isFullySymmetric(output)
  isnothing(symmetric) || push!(properties, symmetric ? "symmetric" : "asymmetric")
  return Dict{String,Any}(
    "region" => region(domain(qr)),
    "dim" => dimension(qr),
    "degree" => qr.degree,
    "quality" => string(getQuality(output)),
    "accuracy" => _output_number(quadratureAccuracy(output), precision),
    "properties" => properties,
    "coordinates" => [String[_output_number(xᵢ, precision) for xᵢ in x] for x in qr.points],
    "weights" => String[_output_number(w, precision) for w in qr.weights])
end
