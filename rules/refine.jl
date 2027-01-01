# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
include("accept.jl")

# Refine compact rules to high precision with a Gauss–Newton iteration on the moment
# equations (see `refine`), and re-write them with `digits` digits and the status `refined`.
#
# If MultiFloats.jl is available, the iteration runs in `Float64x4` (~64 digits, much
# faster than BigFloat) and is finished by a few steps in `BigFloat` with 320 bits, about 30 digits
# more than the files have. Set `REFINE_BITS` to change this. Use the environment in
# this directory to get MultiFloats:
#
#   julia --project=rules -e 'using Pkg; Pkg.instantiate()'
#   julia --project=rules rules/refine.jl [options] rules/compact/WV15/triangle/9-19.yml ...
#
# A file is only replaced if the result is the same rule with a smaller error, see `accept.jl`. Rules with the status
# `published` need the option `--replace-published`. If the rank in the output is smaller than the number of unknowns, there are
# other rules arbitrarily close to this one. The options are:
#
#   --dry-run              change no file
#   --replace-published    replace also `published` rules
#   --error-factor=<x>     allow a change of x times the error of the file, if this is more than the rounding of the published digits
#   --boundary-tol=<x>     put all points up to this distance from the boundary on it, and allow a change of this size. For rules
#                          with prescribed points on the boundary, e.g. Gauss-Lobatto points. Not for rules with inner points this
#                          close to the boundary

const DEFAULT_BITS = parse(Int, get(ENV, "REFINE_BITS", "320"))
const DEFAULT_DIGITS = 64

const MULTIFLOAT_TYPE = try
  @eval import MultiFloats
  MultiFloats.Float64x4
catch
  nothing
end

# Refine the rule in a file, see `replace_rule` for the conditions. The keyword arguments of `replace_rule` can be used.
function refine_rule_file(path::AbstractString; bits::Integer=DEFAULT_BITS, digits::Integer=DEFAULT_DIGITS,
                          tol=nothing, work_type=MULTIFLOAT_TYPE, boundary_tol=nothing, kwargs...)
  setprecision(BigFloat, bits) do
    tol = isnothing(tol) ? BigFloat(10)^(-digits - 8) : BigFloat(tol)
    record, rule = readRule(BigFloat, path)
    failed(reason; after=nothing) = (; path = String(path), ok = false, reason, before = quadratureAccuracy(expand(rule)), after, change = nothing, rank)

    # Points with a larger distance to the boundary than the rounding of the source are not meant to be on it.
    tolerance = something(boundary_tol, rounding_change(published_digits(record)))
    start, rank = rule, nothing
    if !isnothing(work_type)
      # The start with fewer digits is only used if it is better than the numbers in the file.
      fast = refine(CompactQuadratureRule(work_type, rule); boundary_tol=tolerance)
      rank = fast.rank
      if fast.status != :already_accurate && fast.residual < quadratureAccuracy(expand(rule))
        start = CompactQuadratureRule(BigFloat, fast.rule)
      end
    end
    result = refine(start; tol, boundary_tol=tolerance)
    rank = (something(result.rank, rank, "?"), result.unknowns)
    isConverged(result) || return failed("the refinement does not converge ($(result.status))"; after=result.residual)
    refined = result.rule

    status = record.status == "corrected" ? "corrected" : "refined"
    repair = !isnothing(boundary_tol) && _beside_boundary(rule, record.digits, boundary_tol)
    note = refinement_note(record, rule_change(rule, refined); repair)
    return (; replace_rule(path, RuleRecord(record, refined; status, note, digits), refined; boundary_tol, kwargs...)..., rank)
  end
end

function main(args)
  options = filter(startswith("--"), args)
  number(name) = (i = findlast(startswith("--$name="), options); isnothing(i) ? nothing : parse(BigFloat, last(split(options[i], '='))))
  error_factor, boundary_tol = something(number("error-factor"), 0), number("boundary-tol")
  unknown = filter(o -> !(o in ("--dry-run", "--replace-published")) && !startswith(o, r"--(error-factor|boundary-tol)="), options)
  isempty(unknown) || error("Unknown options: $(join(unknown, ", "))")
  dry_run, replace_published = "--dry-run" in options, "--replace-published" in options
  isnothing(MULTIFLOAT_TYPE) && println("MultiFloats.jl not available, refining in BigFloat")
  refused = 0
  for path in setdiff(args, options)
    result = refine_rule_file(path; dry_run, replace_published, error_factor, boundary_tol)
    refused += !result.ok
    println(result.ok ? (dry_run ? "POSSIBLE  " : "REFINED   ") : "UNCHANGED ", result_text(result))
    flush(stdout)
  end
  println("$(length(args) - length(options)) files, $refused unchanged")
end

if abspath(PROGRAM_FILE) == @__FILE__
  main(ARGS)
end
