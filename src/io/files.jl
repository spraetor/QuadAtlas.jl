# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using YAML: load, load_file

"""
    readRule([T,] file::AbstractString)
    readRule([T,] data::AbstractDict)

Read a rule file, or the contents `data` of a YAML file. Returns a [`RuleRecord`](@ref) and a
[`CompactQuadratureRule`](@ref), or a [`QuadratureRule`](@ref) if the file contains all points instead of
the orbits. The number type `T` is by default `Float64`. With `BigFloat`, all
digits of the file are kept, also if the current precision is smaller.

The version of the format is detected. Files of version 1 contain less information: `accuracy` is
`nothing`, and unknown fields are ignored. In files of version 2, all problems are errors, see
[`RuleFormatError`](@ref).

# Example
```julia
record, rule = readRule(BigFloat, "rules/compact/WV15/triangle/5-7.yml")
qr = expand(rule)
```
"""
readRule(::Type{T}, data::AbstractDict) where {T<:Real} = haskey(data, "schema") ? _read_v2(T, data) : _read_v1(T, data)
readRule(::Type{T}, file::AbstractString) where {T<:Real} = readRule(T, load_file(file))
readRule(input) = readRule(Float64, input)

"""
    ruleText(record::RuleRecord, rule)

The text that [`writeRule`](@ref) writes to a file.
"""
function ruleText(record::RuleRecord, rule::Union{CompactQuadratureRule,QuadratureRule})
  isnothing(record.accuracy) && throw(ArgumentError("The accuracy of the rule is not known. Use `RuleRecord(record, rule)` to compute it."))
  if rule isa QuadratureRule
    _check_rule(rule)
    _exact_reference(rule.ref)   # throws if the frame has no name
  end
  T = ctype(rule)
  if T <: AbstractFloat
    bits = T === BigFloat ? minimum(precision, _numbers(rule); init=typemax(Int)) : precision(T)
    record.digits <= bits * log10(2) ||
      throw(ArgumentError("The rule should be written with $(record.digits) digits, but its numbers have only $bits bits."))
  end

  Ω = domaintype(rule)()
  list(xs) = "[" * join(map(_yaml_quote, xs), ", ") * "]"
  io = IOBuffer()
  println(io, "schema: 2")
  println(io, "source:")
  println(io, "  reference: ", _yaml_quote(record.reference))
  isempty(record.original) || println(io, "  original: ", list(record.original))
  isnothing(record.locator) || println(io, "  locator: ", _yaml_quote(record.locator))
  println(io, "domain: ", _yaml_quote(string(Symbol(Ω))))
  println(io, "degree: ", rule.degree)
  isempty(record.family) || println(io, "family: ", list(record.family))
  println(io, "status: ", _yaml_quote(record.status))
  println(io, "quality: ", _yaml_quote(record.quality))
  println(io, "verification:")
  println(io, "  basis: ", _yaml_quote(RULE_VERIFICATION.basis))
  println(io, "  metric: ", _yaml_quote(RULE_VERIFICATION.metric))
  println(io, "  value: ", _yaml_quote(_format_number(record.accuracy, 2)))
  isnothing(record.note) || println(io, "note: ", _yaml_quote(record.note))
  println(io, "digits: ", record.digits)
  _write_rule(io, rule, x -> _yaml_quote(_format_number(x, record.digits)))
  text = String(take!(io))

  errors = _format_errors(load(text))
  isempty(errors) || throw(RuleFormatError(errors))
  return text
end

_yaml_quote(s::AbstractString) = "'$(replace(s, "'" => "''"))'"

# The fields after `digits`. The function `number` returns the text of a number.
function _write_rule(io::IO, rule::CompactQuadratureRule, number)
  println(io, "orbit_basis: ", _yaml_quote(catalogName(rule.domain)))
  println(io, "weight_convention: 'unit-measure'")
  println(io, "orbits:")
  for kind in orbitCatalog(rule.domain), block in eachorbit(rule)
    block.kind === kind || continue
    println(io, "  - kind: ", _yaml_quote(string(orbitName(kind))))
    isempty(block.params) || println(io, "    parameters: [", join(map(number, block.params), ", "), "]")
    isnothing(block.weight) || println(io, "    weight: ", number(block.weight))
  end
end

function _write_rule(io::IO, qr::QuadratureRule, number)
  frame = _frame_name(qr.ref)
  frame == first(first(FRAMES)) || println(io, "frame: ", _yaml_quote(frame))
  println(io, "weight_convention: 'reference-volume'")
  println(io, "points:")
  for (x, w) in zip(qr.points, qr.weights)
    println(io, "  - coordinates: [", join(map(number, x), ", "), "]")
    println(io, "    weight: ", number(w))
  end
end

_numbers(rule::CompactQuadratureRule{Ω,T}) where {Ω,T} =
  T[x for b in eachorbit(rule) for x in (b.params..., (isnothing(b.weight) ? () : (b.weight,))...) if !iszero(x)]

_numbers(qr::QuadratureRule{Ω,T}) where {Ω,T} = T[x for v in (qr.points..., qr.weights) for x in v if !iszero(x)]

"""
    writeRule(file::AbstractString, record::RuleRecord, rule)

Write a rule file of version 2. The orbits of a [`CompactQuadratureRule`](@ref) are sorted by their kind.
For a [`QuadratureRule`](@ref), the file contains all points and weights. Its reference element must be the
canonical one or the one of DUNE, see [`duneReferenceElement`](@ref). Writing a rule that was read with
[`readRule`](@ref) as `BigFloat` gives the same file.

If the rule was changed, use `RuleRecord(record, rule)` to update the quality and the accuracy.

# Example
```julia
record, rule = readRule(BigFloat, file)
refined = refine(rule).rule
writeRule(file, RuleRecord(record, refined; status="refined", digits=64), refined)

qr = transform(expand(refined), duneReferenceElement(refined.domain))
writeRule(expanded_file, RuleRecord(record, qr; status="refined", digits=64), qr)
```
"""
function writeRule(file::AbstractString, record::RuleRecord, rule::Union{CompactQuadratureRule,QuadratureRule})
  text = ruleText(record, rule)   # nothing is written if this fails
  write(file, text)
  return nothing
end

"""
    validateRule(file::AbstractString; verify=true)

Check a rule file of version 2 and return the list of all problems. In addition to the format, the text
must be the same as written by [`writeRule`](@ref). With `verify`, the quality and the accuracy are
computed and compared with the file.
"""
function validateRule(file::AbstractString; verify::Bool=true)
  text = read(file, String)
  data = try
    load(text)
  catch e
    return ["not a YAML file: " * sprint(showerror, e)]
  end
  errors = _format_errors(data)
  isempty(errors) || return errors
  record, rule = readRule(BigFloat, data)
  ruleText(record, rule) == text || push!(errors, "the text is not in the standard form, write the file with `writeRule`")
  if verify
    quality, accuracy = _verify(rule, record.digits)
    quality == record.quality || push!(errors, "quality: expected $quality, got $(record.quality)")
    # allow another rounding of the second digit
    abs(accuracy - record.accuracy) <= 0.1 * accuracy ||
      push!(errors, "verification.value: expected $(_format_number(accuracy, 2)), got $(_format_number(record.accuracy, 2))")
  end
  return errors
end
