# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Reading rule files of version 1. The conversion of the orbits is in orbits/legacy.jl.
#
# The accuracy in these files was computed with another basis, so it is not used. The status is not
# in the file, except for the text that `rules/refine.jl` writes to the note.

# The bibliography keys of the original publications as a list. The value can be a string or a list.
_original_list(::Nothing) = String[]
_original_list(s::AbstractString) = isempty(strip(s)) ? String[] : [String(strip(s))]
_original_list(v::AbstractVector) = String[String(strip(string(x))) for x in v if !isnothing(x) && !isempty(strip(string(x)))]

function _read_v1(::Type{T}, data::AbstractDict) where {T<:Real}
  haskey(data, "coordinates") && return _read_v1_expanded(T, data)
  # with exact numbers to find the number of digits
  exact = _read_v1_rule(Rational{BigInt}, data)
  digits = maximum(_significant_digits, [orbitParameters(exact); hasWeights(exact) ? orbitWeights(exact) : big(1)//1])

  return _v1_record(data, string(data["quality"]), digits), _with_digits(() -> CompactQuadratureRule(T, exact), digits)
end

# Files with all points and weights on the canonical reference element
function _read_v1_expanded(::Type{T}, data::AbstractDict) where {T<:Real}
  Ω = domain(data["dim"], data["region"])
  properties = Symbol[Symbol(p) for p in data["properties"]]
  digits = maximum(x -> _significant_digits(string(x)), Iterators.flatten((data["weights"], data["coordinates"]...)))
  rule = _with_digits(() -> _expanded_rule(T, ReferenceElement(Ω), Int(data["degree"]), data["coordinates"], data["weights"]), digits)
  return _v1_record(data, string(getQuality(properties)), digits), rule
end

function _v1_record(data::AbstractDict, quality::AbstractString, digits::Integer)
  texts = [string(data[key]) for key in ("note", "comment") if !isnothing(get(data, key, nothing))]
  note = isempty(texts) ? nothing : join(strip.(texts), "; ")
  return RuleRecord(; reference = string(get(data, "reference", "unknown")), original = _original_list(get(data, "original", nothing)),
    status = !isnothing(note) && occursin("refined", note) ? "refined" : "published",
    quality, note, digits)
end

