# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The words that are allowed in rule files of version 2, see docs/src/format.md
const RULE_FAMILIES = ("gauss", "gauss-lobatto", "hierarchical-gauss-lobatto", "interpolation", "mass-lumping", "analytic")
const RULE_STATUS = ("published", "refined", "corrected", "broken")
const RULE_QUALITIES = ("PI", "PB", "PO", "NI", "NB", "NO")
const RULE_VERIFICATION = (basis = "orthonormal-modal", metric = "max-abs-moment-residual")

# Rules with a larger error are broken.
const BROKEN_RULE_ACCURACY = 1e-8

# Whether a rule with the given error is broken. This is the only limit for rules of the database: the
# reader, the exporter and the tests use it. The error is rounded to two digits as in the files, so that a
# value next to the limit has the same result before and after it is written.
_is_broken(accuracy::Real) = !isfinite(accuracy) || _parse(Float64, _format_number(accuracy, 2)) > BROKEN_RULE_ACCURACY

"""
    RuleRecord(rule; reference, digits, kwargs...)
    RuleRecord(record::RuleRecord, rule; kwargs...)

The information in a rule file besides the rule itself, which is a [`CompactQuadratureRule`](@ref) or a
[`QuadratureRule`](@ref). The page "File format" of the documentation
describes all fields:

- `reference`, `original`, `locator`: the source of the rule
- `family`: a list of names
- `status`: `"published"` (default), `"refined"`, `"corrected"` or `"broken"`
- `quality`: for example `"PI"`. A record that was read from a file contains the text of the file. Use
  [`getQuality`](@ref) to compute it from the rule, or [`validateRule`](@ref) to compare both
- `accuracy`: the error of the rule, or `nothing` if it is not known
- `note`: a text or `nothing`
- `digits`: the number of significant digits of the parameters or coordinates, and of the weights

The constructors compute `quality` and `accuracy` from the numbers rounded to `digits` digits. All other fields are keyword arguments. With a `record`, they are taken from there if they
are not given.
"""
struct RuleRecord
  reference::String
  original::Vector{String}
  locator::Union{String,Nothing}
  family::Vector{String}
  status::String
  quality::String
  accuracy::Union{Float64,Nothing}
  note::Union{String,Nothing}
  digits::Int
end

RuleRecord(; reference, original=String[], locator=nothing, family=String[], status="published", quality, accuracy=nothing, note=nothing, digits) =
  RuleRecord(reference, original, locator, family, status, quality, accuracy, note, digits)

function RuleRecord(rule::Union{CompactQuadratureRule,QuadratureRule}; digits::Integer, kwargs...)
  quality, accuracy = _verify(_rounded(rule, digits), digits)
  return RuleRecord(; kwargs..., quality, accuracy, digits)
end

function RuleRecord(record::RuleRecord, rule::Union{CompactQuadratureRule,QuadratureRule}; kwargs...)
  fields = (; (name => getfield(record, name) for name in (:reference, :original, :locator, :family, :status, :note, :digits))...)
  return RuleRecord(rule; fields..., kwargs...)
end

Base.:(==)(a::RuleRecord, b::RuleRecord) = all(isequal(getfield(a, name), getfield(b, name)) for name in fieldnames(RuleRecord))
Base.hash(r::RuleRecord, h::UInt) = foldl((h, name) -> hash(getfield(r, name), h), fieldnames(RuleRecord); init=h)

# Call `f` with a precision of BigFloat that is enough to keep `digits` decimal digits and some
# more for rounding errors, but at least the current precision.
_with_digits(f, digits::Integer) =
  setprecision(f, BigFloat, max(precision(BigFloat), ceil(Int, (digits + 20) * log2(10))))

# The quality and the accuracy as they are written to a file, for a rule that is rounded to `digits`
# digits.
_verify(rule::CompactQuadratureRule, digits::Integer) =
  _verify(_with_digits(() -> expand(CompactQuadratureRule(BigFloat, rule)), digits), digits)

function _verify(qr::QuadratureRule, digits::Integer)
  _with_digits(digits) do
    accuracy = quadratureAccuracy(qr)
    # an exact rule has only the rounding error of this computation
    accuracy < exp10(-BigFloat(digits + 10)) && (accuracy = zero(accuracy))
    quality = getQuality(getProperties(qr.ref, qr.points, qr.weights; tol=RULE_BOUNDARY_TOLERANCE))
    return string(quality), _parse(Float64, _format_number(accuracy, 2))
  end
end

# The rule with the numbers rounded to `digits` digits as they are written to a file.
function _rounded(rule::CompactQuadratureRule{Ω}, digits::Integer) where {Ω}
  _with_digits(digits) do
    round(x) = _parse(BigFloat, _format_number(x, digits))
    orbits = [OrbitBlock(BigFloat, b.kind, map(round, b.params), isnothing(b.weight) ? nothing : round(b.weight)) for b in eachorbit(rule)]
    return CompactQuadratureRule{Ω,BigFloat}(rule.domain, rule.degree, OrbitBlocks{Ω,BigFloat}(orbits))
  end
end

function _rounded(qr::QuadratureRule{Ω}, digits::Integer) where {Ω}
  _with_digits(digits) do
    number(x) = _format_number(x, digits)
    return _expanded_rule(BigFloat, _exact_reference(qr.ref), qr.degree, map(x -> number.(x), qr.points), number.(qr.weights))
  end
end

# The reference element without rounding errors
function _exact_reference(ref::ReferenceElement)
  name = _frame_name(ref)
  isnothing(name) && throw(ArgumentError("The reference element has no name in the file format. " *
    "Use `canonical(qr)` or `transform(qr, duneReferenceElement(domain(qr)))`."))
  return _frame_element(name, domain(ref))
end
