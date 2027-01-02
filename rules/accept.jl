# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The decision whether a changed rule can replace the rule in a file, used by `refine.jl` and
# `optimize.jl`.

using QuadAtlas
using Printf: @sprintf

# The largest number of digits printed in the source, if this is less than in our files.
const SOURCE_DIGITS = Dict("Dun85a" => 15, "Dun85b" => 15, "PH75b" => 20, "WB86" => 15, "Gat88" => 16, "Gun75" => 12, "Hil77" => 9, "LJ75" => 16, "LL24" => 16, "Pap15" => 16, "Pap16" => 17, "Tay08" => 17, "TWB05" => 13, "WX03" => 16, "XG10" => 16)

# The number of digits that were taken from the source, if the source has more. The field `digits` can be a bit larger,
# because the weights were converted to another convention.
const IMPORTED_DIGITS = Dict("JS21" => 33, "WV15" => 33)

published_digits(record::RuleRecord) = min(record.digits, get(SOURCE_DIGITS, record.reference, record.digits),
  get(IMPORTED_DIGITS, record.reference, record.digits))

# The largest change that can be explained by the rounding of numbers with this many digits: one unit in the
# last digit of a number between 1 and 10.
rounding_change(digits::Integer) = exp10(BigFloat(1 - digits))

# The path of a rule below the directory of the database, `<reference>/<domain>/<name>.yml`
rule_path(path::AbstractString) = joinpath(last(splitpath(abspath(path)), 3)...)

_kinds(rule::CompactQuadratureRule) = [block.kind for block in eachorbit(rule)]
_all_weights(rule::CompactQuadratureRule) = hasWeights(rule) ? orbitWeights(rule) : getCompactWeights(rule)

# The largest change of the parameters and of the weights, relative to numbers larger than 1. The orbits of
# both rules must have the same kinds in the same order.
function rule_change(old::CompactQuadratureRule, new::CompactQuadratureRule)
  change(xs, ys) = maximum(abs(x - y) / max(1, abs(x)) for (x, y) in zip(xs, ys); init=zero(BigFloat))
  return (points = change(orbitParameters(old), orbitParameters(new)), weights = change(_all_weights(old), _all_weights(new)))
end

# The location of the points of each orbit: 0 outside, 1 on the boundary, 2 inside
function _locations(rule::CompactQuadratureRule)
  map(eachorbit(rule)) do block
    orbit = CompactQuadratureRule(rule.domain, 0, [OrbitBlock(block.kind, block.params, one(BigFloat))])
    return findfirst(last(string(getQuality(expand(orbit)))), "OBI") - 1
  end
end

# Whether all points of `old` on the boundary are on the same facets in `new`, up to the rounding of the numbers in
# each of the files. By symmetry, one point of each orbit is sufficient.
function _keeps_facets(old, new, old_tol, new_tol)
  distances(rule, block) = QuadAtlas._facet_distances(rule.domain, cartesianCoordinates(rule.domain, first(expand(block))))
  return all(zip(eachorbit(old), eachorbit(new))) do (a, b)
    all(abs(y) <= new_tol for (x, y) in zip(distances(old, a), distances(new, b)) if abs(x) <= old_tol)
  end
end

# Whether a point has a distance of at most `tol` to a facet, but is not on it, up to the rounding of the numbers with
# `digits` digits: a point on the edge between two vertices has the distance 1 - a - b, which is not exactly 0.
_beside_boundary(rule, digits, tol) = any(eachorbit(rule)) do block
  x = cartesianCoordinates(rule.domain, first(expand(block)))
  any(d -> rounding_change(digits) < abs(d) <= tol, QuadAtlas._facet_distances(rule.domain, x))
end

# Compare two rules as they are read from files. Returns the reason why `new` cannot replace `old`, or `nothing`.
# With `repair`, the error can be larger if the old rule has points beside the boundary, and the new one has the
# accuracy of its digits.
function _refusal(old, new, change, errors, max_change, tols; repair=false, digits=(0, 0))
  old.domain == new.domain && old.degree == new.degree || return "another domain or degree"
  _kinds(old) == _kinds(new) || return "other orbits"
  if repair
    _beside_boundary(new, last(digits), first(tols)) && return "a point stays beside the boundary"
    _beside_boundary(old, first(digits), first(tols)) || errors.after < errors.before || return "the error is not smaller"
    errors.after < max(errors.before, exp10(BigFloat(3 - last(digits)))) || return "the error is too large"
  else
    errors.after < errors.before || return "the error is not smaller"
  end
  max(change.points, change.weights) <= max_change || return @sprintf("the change is larger than %.1e", max_change)
  sign.(_all_weights(old)) == sign.(_all_weights(new)) || return "the sign of a weight changes"
  all(_locations(new) .>= _locations(old)) || return "a point moves to the boundary or outside"
  _keeps_facets(old, new, tols...) || return "a point on the boundary leaves its facet"
  return nothing
end

"""
    replace_rule(path, record, rule; target=path, replace_published=false, max_change, error_factor=0, boundary_tol,
                 dry_run=false)

Replace the rule file `path` by `rule`, if this is the same rule with a smaller error. The candidate is written to a
temporary file and read again, and only these numbers are used for the decision:

- the file is valid, see `validateRule`, and has the same domain, degree and orbits
- the error is smaller than the one of the file `path`
- points and weights change by at most `max_change`, by default the rounding of the published numbers. If the numbers
  are less accurate than their digits, use `error_factor` to allow also a change of this factor times the error of the file
- all weights keep their sign, and no point moves from the inside to the boundary or outside
- points on a facet of the boundary, up to the rounding of the numbers, stay there
- with `boundary_tol`, all points up to this distance from a facet belong on it. Then a change of this size is allowed. If the
  file has such points beside the boundary, the error can be larger than before, up to the rounding of the new digits
- a rule with the status `published` is only replaced with `replace_published=true`

The file is replaced in one step, so it is never incomplete. With another `target`, the candidate is written there and
`path` is not changed. This is for results that are another rule: then only the format and the error are checked.

Returns a named tuple with the fields `path`, `ok`, `reason` (a text, or `nothing`), `before` and `after` (the errors) and
`change` (of the `points` and `weights`). Fields that are not known are `nothing`.
"""
function replace_rule(path::AbstractString, record::RuleRecord, rule::CompactQuadratureRule; target::AbstractString=path,
                      replace_published::Bool=false, max_change::Union{Nothing,Real}=nothing,
                      error_factor::Real=0, boundary_tol::Union{Nothing,Real}=nothing, dry_run::Bool=false)
  old_record, _ = readRule(BigFloat, path)
  bits = max(precision(BigFloat), ceil(Int, (max(old_record.digits, record.digits) + 20) * log2(10)))
  setprecision(BigFloat, bits) do
    before = after = change = nothing
    result(reason) = (; path = String(path), ok = isnothing(reason), reason, before, after, change)

    old = last(readRule(BigFloat, path))
    in_place = abspath(target) == abspath(path)
    rounding = rounding_change(published_digits(old_record))
    max_change = something(max_change, max(rounding, something(boundary_tol, 0)))
    dir = dry_run ? tempdir() : mkpath(dirname(abspath(target)))   # renaming needs the same file system
    tmp, io = mktemp(dir)
    close(io)
    try
      try
        writeRule(tmp, record, rule)
      catch e
        e isa Union{ArgumentError,RuleFormatError} || rethrow()
        return result("cannot be written: " * sprint(showerror, e))
      end
      problems = validateRule(tmp)
      isempty(problems) || return result("the file is not valid: " * join(problems, "; "))
      new = last(readRule(BigFloat, tmp))

      before, after = quadratureAccuracy(expand(old)), quadratureAccuracy(expand(new))
      max_change = max(max_change, error_factor * before)
      _kinds(old) == _kinds(new) && (change = rule_change(old, new))
      reason = in_place ? _refusal(old, new, change, (; before, after), max_change,
          (something(boundary_tol, rounding), rounding_change(record.digits)); repair=!isnothing(boundary_tol),
          digits=(old_record.digits, record.digits)) :
        after < before ? nothing : "the error is not smaller"
      if isnothing(reason) && in_place && old_record.status == "published" && !replace_published
        reason = "published rules are only replaced on request"
      end
      if isnothing(reason) && !dry_run
        chmod(tmp, isfile(target) ? filemode(target) & 0o777 : 0o644)
        Base.Filesystem.rename(tmp, target)
      end
      return result(reason)
    finally
      rm(tmp; force=true)
    end
  end
end

_number(x) = isnothing(x) ? "?" : @sprintf("%.1e", x)

# One line for the output of the scripts
result_text(r) = string(r.path, "  error ", _number(r.before), " -> ", _number(r.after),
  isnothing(r.change) ? "" : ", change of points $(_number(r.change.points)), weights $(_number(r.change.weights))",
  hasproperty(r, :rank) ? ", rank $(r.rank[1]) of $(r.rank[2])" : "",
  isnothing(r.reason) ? "" : ": $(r.reason)")

# The note of a refined rule: the published digits and the largest change. A rule that is refined again gets a note only
# if its points are moved back to the boundary.
function refinement_note(record::RuleRecord, change; repair::Bool=false)
  largest = "largest change $(_number(max(change.points, change.weights)))"
  text = record.status == "published" ? "refined from $(published_digits(record)) digits, $largest" :
    repair ? "points moved back to the boundary, $largest" : nothing
  isnothing(text) && return record.note
  return isnothing(record.note) ? text : "$(record.note); $text"
end
