# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Reading rule files of version 2, see docs/src/format.md. The same rules are given as JSON schemas
# in rules/schema.

"""
    RuleFormatError(errors)

The contents of a rule file do not follow the format. `errors` is the list of all problems.
"""
struct RuleFormatError <: Exception
  errors::Vector{String}
end

function Base.showerror(io::IO, e::RuleFormatError)
  print(io, "RuleFormatError: The rule does not follow the file format:")
  foreach(error -> print(io, "\n  ", error), e.errors)
end

const RULE_DOMAINS = Dict(string(Symbol(Ω)) => Ω for Ω in
  (Point(), Line(), Triangle(), Quadrilateral(), Tetrahedron(), Hexahedron(), Prism(), Pyramid()))

# Check a field with the function `check`, which returns whether the value is valid.
# All problems are added to `errors`. Return whether the field exists and is valid.
function _check_field!(errors, data::AbstractDict, prefix, name, check, expected; required::Bool=true)
  if !haskey(data, name)
    required && push!(errors, "$prefix$name: the field is missing")
    return false
  end
  ok = check(data[name])
  ok || push!(errors, "$prefix$name: expected $expected, got $(repr(data[name]))")
  return ok
end

_check_unknown!(errors, data::AbstractDict, prefix, names) =
  for key in sort!([string(k) for k in keys(data)])
    key in names || push!(errors, "$prefix$key: unknown field")
  end

_is_text(x) = x isa AbstractString && !isempty(x) && !any(iscntrl, x)
_is_key(x) = x isa AbstractString && occursin(r"^[A-Za-z][A-Za-z0-9:_-]*$", x)
_is_integer(x, min) = x isa Integer && !(x isa Bool) && x >= min
_is_number(x) = x isa AbstractString && occursin(RULE_NUMBER, x)
_is_word(words) = x -> x isa AbstractString && x in words
_is_list(check) = x -> x isa AbstractVector && !isempty(x) && all(check, x) && allunique(x)

_one_of(words) = "one of " * join(words, ", ")

# All problems of the contents of a file of version 2, without computing anything with the rule
function _format_errors(data)
  data isa AbstractDict || return ["expected a mapping, got $(typeof(data))"]
  errors = String[]
  # a file contains either the orbits or all points
  expanded = haskey(data, "points")
  _check_unknown!(errors, data, "", ("schema", "source", "domain", "degree", "family", "status", "quality",
    "verification", "note", "digits", "weight_convention", (expanded ? ("frame", "points") : ("orbit_basis", "orbits"))...))
  field(name, check, expected; kwargs...) = _check_field!(errors, data, "", name, check, expected; kwargs...)
  number = "a string with a number like '-1.25e-01'"

  field("schema", x -> x === 2, "2")
  if field("source", x -> x isa AbstractDict, "a mapping")
    source = data["source"]
    _check_unknown!(errors, source, "source.", ("reference", "original", "locator"))
    _check_field!(errors, source, "source.", "reference", _is_key, "a bibliography key")
    _check_field!(errors, source, "source.", "original", _is_list(_is_key), "a list of different bibliography keys"; required=false)
    _check_field!(errors, source, "source.", "locator", _is_text, "a text in one line"; required=false)
  end
  has_domain = field("domain", _is_word(keys(RULE_DOMAINS)), _one_of(sort!(collect(keys(RULE_DOMAINS)))))
  field("degree", x -> _is_integer(x, 0), "a non-negative integer")
  field("family", _is_list(_is_word(RULE_FAMILIES)), "a list of different names from " * join(RULE_FAMILIES, ", "); required=false)
  has_status = field("status", _is_word(RULE_STATUS), _one_of(RULE_STATUS))
  field("quality", _is_word(RULE_QUALITIES), _one_of(RULE_QUALITIES))
  field("note", _is_text, "a text in one line"; required = has_status && data["status"] in ("corrected", "broken"))

  if field("verification", x -> x isa AbstractDict, "a mapping")
    verification = data["verification"]
    _check_unknown!(errors, verification, "verification.", ("basis", "metric", "value"))
    for name in keys(RULE_VERIFICATION)
      expected = RULE_VERIFICATION[name]
      _check_field!(errors, verification, "verification.", string(name), ==(expected), expected)
    end
    if _check_field!(errors, verification, "verification.", "value", x -> _is_number(x) && !startswith(x, "-"), number) && has_status
      broken = _is_broken(_parse(Float64, verification["value"]))
      broken == (data["status"] == "broken") ||
        push!(errors, "status: a rule is broken if and only if verification.value is larger than $BROKEN_RULE_ACCURACY")
    end
  end

  has_digits = field("digits", x -> _is_integer(x, 1), "a positive integer")
  max_digits = has_digits ? data["digits"] : typemax(Int)
  if expanded
    field("frame", _is_word(first.(FRAMES[2:end])), _one_of(first.(FRAMES[2:end])); required=false)
    field("weight_convention", ==("reference-volume"), "reference-volume")
    if field("points", x -> x isa AbstractVector && !isempty(x) && all(p -> p isa AbstractDict, x), "a list of mappings") && has_domain
      _point_errors!(errors, RULE_DOMAINS[data["domain"]], data["points"], max_digits)
    end
    return errors
  end
  field("weight_convention", ==("unit-measure"), "unit-measure")
  has_basis = field("orbit_basis", ==(catalogName(Triangle())), catalogName(Triangle()))
  if field("orbits", x -> x isa AbstractVector && !isempty(x) && all(o -> o isa AbstractDict, x), "a list of mappings") && has_domain && has_basis
    _orbit_errors!(errors, RULE_DOMAINS[data["domain"]], data["orbits"], max_digits)
  end
  return errors
end

# Numbers with at most `digits` digits
_is_number(x, digits) = _is_number(x) && _significant_digits(x) <= digits
const EXPECTED_NUMBER = "with a number like '-1.25e-01' and at most `digits` digits"

function _point_errors!(errors, Ω::AbstractDomain, points, digits::Integer)
  d = dimension(Ω)
  for (j, point) in enumerate(points)
    prefix = "points[$j]."
    _check_unknown!(errors, point, prefix, ("coordinates", "weight"))
    _check_field!(errors, point, prefix, "coordinates", x -> x isa AbstractVector && length(x) == d && all(c -> _is_number(c, digits), x),
      "a list of $d strings $EXPECTED_NUMBER")
    _check_field!(errors, point, prefix, "weight", x -> _is_number(x, digits), "a string $EXPECTED_NUMBER")
  end
end

function _orbit_errors!(errors, Ω::AbstractDomain, orbits, digits::Integer)
  names = [string(orbitName(kind)) for kind in orbitCatalog(Ω)]
  number(x) = _is_number(x, digits)
  previous = 0
  for (j, orbit) in enumerate(orbits)
    prefix = "orbits[$j]."
    _check_unknown!(errors, orbit, prefix, ("kind", "parameters", "weight"))
    haskey(orbit, "weight") == haskey(first(orbits), "weight") ||
      push!(errors, "$(prefix)weight: either all orbits must have a weight or none of them")
    _check_field!(errors, orbit, prefix, "weight", number, "a string $EXPECTED_NUMBER"; required=false)

    _check_field!(errors, orbit, prefix, "kind", _is_word(names), _one_of(names)) || continue
    index = findfirst(==(orbit["kind"]), names)
    index < previous && push!(errors, "$(prefix)kind: the orbits are not in the order of the catalog")
    previous = max(previous, index)
    n = nparams(orbitCatalog(Ω)[index])
    if n > 0
      _check_field!(errors, orbit, prefix, "parameters", x -> x isa AbstractVector && length(x) == n && all(number, x),
        "a list of $n strings $EXPECTED_NUMBER")
    elseif haskey(orbit, "parameters")
      push!(errors, "$(prefix)parameters: orbits of the kind $(orbit["kind"]) have no parameters")
    end
  end
end

function _read_v2(::Type{T}, data::AbstractDict) where {T<:Real}
  errors = _format_errors(data)
  isempty(errors) || throw(RuleFormatError(errors))
  source, digits = data["source"], Int(data["digits"])
  record = RuleRecord(;
    reference = source["reference"], original = String[x for x in get(source, "original", [])], locator = get(source, "locator", nothing),
    family = String[x for x in get(data, "family", [])], status = data["status"], quality = data["quality"],
    accuracy = _parse(Float64, data["verification"]["value"]), note = get(data, "note", nothing), digits)
  Ω = RULE_DOMAINS[data["domain"]]
  if haskey(data, "points")
    ref = _frame_element(get(data, "frame", first(first(FRAMES))), Ω)
    coordinates, weights = [p["coordinates"] for p in data["points"]], [p["weight"] for p in data["points"]]
    return record, _with_digits(() -> _expanded_rule(T, ref, Int(data["degree"]), coordinates, weights), digits)
  end
  rule = _with_digits(digits) do
    orbits = OrbitBlocks{typeof(Ω),T}()
    for orbit in data["orbits"]
      params = T[_parse(T, x) for x in get(orbit, "parameters", [])]
      push!(orbits, OrbitBlock(T, orbitKind(Ω, Symbol(orbit["kind"])), params, haskey(orbit, "weight") ? _parse(T, orbit["weight"]) : nothing))
    end
    return CompactQuadratureRule{typeof(Ω),T}(Ω, Int(data["degree"]), orbits)
  end
  return record, rule
end

# A rule from lists of numbers in a file
function _expanded_rule(::Type{T}, ref::ReferenceElement{Ω}, degree::Integer, coordinates, weights) where {T<:Real,Ω}
  P = SVector{dimension(Ω),T}
  points = P[P(_parse.(T, x)) for x in coordinates]
  return QuadratureRule{Ω,T,P}(ref, degree, points, T[_parse(T, w) for w in weights])
end
