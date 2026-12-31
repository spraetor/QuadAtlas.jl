# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using Printf: @sprintf

# The text form of numbers in rule files of version 2: `-1.25e-01`, without trailing zeros, or `0`.

const RULE_NUMBER = r"^(0|-?[1-9](\.[0-9]*[1-9])?e[+-][0-9]{2,})$"

# The number `x` rounded to `digits` significant digits
function _format_number(x::Union{Base.IEEEFloat,BigFloat}, digits::Integer)
  isfinite(x) || throw(ArgumentError("Cannot write the number $x."))
  iszero(x) && return "0"
  mantissa, exponent = split(@sprintf("%.*e", digits - 1, x), 'e')
  return _strip_zeros(mantissa) * "e" * exponent
end

# Other number types, for example rational numbers or Double64
function _format_number(x::Real, digits::Integer)
  # enough bits that rounding twice gives the same digits
  setprecision(() -> _format_number(BigFloat(x), digits), BigFloat, 2 * ceil(Int, digits * log2(10)) + 64)
end

_strip_zeros(s::AbstractString) = occursin('.', s) ? rstrip(rstrip(s, '0'), '.') : s

# The number of significant digits of a decimal number
function _significant_digits(s::AbstractString)
  mantissa = lstrip(replace(first(split(lowercase(s), 'e')), r"[-+.]" => ""), '0')
  return max(1, length(rstrip(mantissa, '0')))
end

# The exact value of a decimal number
function _parse(::Type{Rational{BigInt}}, s::AbstractString)
  m = match(r"^([-+]?)([0-9]+)(?:\.([0-9]*))?(?:[eE]([-+]?[0-9]+))?$", strip(s))
  isnothing(m) && throw(ArgumentError("Expected a decimal number, got \"$s\"."))
  fraction = something(m[3], "")
  value = parse(BigInt, m[2] * fraction)
  exponent = parse(Int, something(m[4], "0")) - length(fraction)
  x = exponent >= 0 ? value * big(10)^exponent // big(1) : value // big(10)^(-exponent)
  return m[1] == "-" ? -x : x
end

# The number of significant digits that are needed to write `x` without rounding. The denominator
# must have only the prime factors 2 and 5.
function _significant_digits(x::Rational{BigInt})
  iszero(x) && return 1
  q, k = denominator(x), 0
  while !isone(q)
    g = gcd(q, 10)
    isone(g) && throw(ArgumentError("The number $x has no finite decimal representation."))
    q ÷= g
    k += 1
  end
  return length(rstrip(string(abs(numerator(x * big(10)^k))), '0'))
end
