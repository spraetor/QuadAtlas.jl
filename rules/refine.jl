# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
include("accept.jl")

# Refine compact rules to high precision with a Gauss–Newton iteration on the moment
# equations (see `refine`), and re-write them with `digits` digits and the status `refined`.
#
# If MultiFloats.jl is available, the iteration runs in `Float64x4` (~64 digits, much
# faster than BigFloat) and is finished by a few steps in `BigFloat`. The Jacobian is
# approximated by finite differences, so the attainable residual is about eps^(2/3) of
# the working type: 256 bits suffice for well-conditioned rules, 512 bits (the default,
# or set `REFINE_BITS`) reach ~1e-99 also for the harder ones. Use the environment in
# this directory to get MultiFloats:
#
#   julia --project=rules -e 'using Pkg; Pkg.instantiate()'
#   julia --project=rules rules/refine.jl [--dry-run] [--replace-published] rules/compact/WV15/triangle/9-19.yml ...
#
# A file is only replaced if the result is the same rule with a smaller error, see `accept.jl`. Rules with the status
# `published` need the option `--replace-published`. With `--dry-run`, no file is changed.

const DEFAULT_BITS = parse(Int, get(ENV, "REFINE_BITS", "512"))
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
    tol = isnothing(tol) ? BigFloat(10)^(-digits + 4) : BigFloat(tol)
    record, rule = readRule(BigFloat, path)
    failed(reason; after=nothing) = (; path = String(path), ok = false, reason, before = quadratureAccuracy(expand(rule)), after, change = nothing)

    refined = try
      if isnothing(work_type)
        refine(rule)
      else
        fast = refine(CompactQuadratureRule(work_type, rule))
        refine(CompactQuadratureRule(BigFloat, fast); maxiters=4, tol=BigFloat(10)^(-digits - 8))
      end
    catch e
      # for example a singular system of equations
      e isa InterruptException && rethrow()
      return failed("the refinement failed: " * first(split(sprint(showerror, e), '\n')))
    end
    after = quadratureAccuracy(expand(refined))
    after < tol || return failed("the refinement does not converge"; after)

    status = record.status == "corrected" ? "corrected" : "refined"
    note = refinement_note(record, rule_change(rule, refined))
    return replace_rule(path, RuleRecord(record, refined; status, note, digits), refined; kwargs...)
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
