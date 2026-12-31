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
#   julia --project=rules rules/refine.jl [--dry-run] [--replace-published] rules/compact/WV15/triangle/9-19.yml ...
#
# A file is only replaced if the result is the same rule with a smaller error, see `accept.jl`. Rules with the status
# `published` need the option `--replace-published`. If the rank in the output is smaller than the number of unknowns, there are
# other rules arbitrarily close to this one. With `--dry-run`, no file is changed.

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
                          tol=nothing, work_type=MULTIFLOAT_TYPE, kwargs...)
  setprecision(BigFloat, bits) do
    tol = isnothing(tol) ? BigFloat(10)^(-digits - 8) : BigFloat(tol)
    record, rule = readRule(BigFloat, path)
    failed(reason; after=nothing) = (; path = String(path), ok = false, reason, before = quadratureAccuracy(expand(rule)), after, change = nothing, rank)

    # Points with a larger distance to the boundary than the rounding of the source are not meant to be on it.
    boundary_tol = rounding_change(published_digits(record))
    start, rank = rule, nothing
    if !isnothing(work_type)
      # The start with fewer digits is only used if it is better than the numbers in the file.
      fast = refine(CompactQuadratureRule(work_type, rule); boundary_tol)
      rank = fast.rank
      if fast.status != :already_accurate && fast.residual < quadratureAccuracy(expand(rule))
        start = CompactQuadratureRule(BigFloat, fast.rule)
      end
    end
    result = refine(start; tol, boundary_tol)
    rank = (something(result.rank, rank, "?"), result.unknowns)
    isConverged(result) || return failed("the refinement does not converge ($(result.status))"; after=result.residual)
    refined = result.rule

    status = record.status == "corrected" ? "corrected" : "refined"
    note = refinement_note(record, rule_change(rule, refined))
    return (; replace_rule(path, RuleRecord(record, refined; status, note, digits), refined; kwargs...)..., rank)
  end
end

function main(args)
  options = filter(startswith("--"), args)
  unknown = setdiff(options, ["--dry-run", "--replace-published"])
  isempty(unknown) || error("Unknown options: $(join(unknown, ", "))")
  dry_run, replace_published = "--dry-run" in options, "--replace-published" in options
  isnothing(MULTIFLOAT_TYPE) && println("MultiFloats.jl not available, refining in BigFloat")
  refused = 0
  for path in setdiff(args, options)
    result = refine_rule_file(path; dry_run, replace_published)
    refused += !result.ok
    println(result.ok ? (dry_run ? "POSSIBLE  " : "REFINED   ") : "UNCHANGED ", result_text(result))
    flush(stdout)
  end
  println("$(length(args) - length(options)) files, $refused unchanged")
end

if abspath(PROGRAM_FILE) == @__FILE__
  main(ARGS)
end
