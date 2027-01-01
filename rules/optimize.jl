# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using NonlinearSolve: NonlinearSolve
using Base: Filesystem
using Printf: @sprintf
include("accept.jl")

const DEFAULT_ACCURACY_THRESHOLD = big"1e-20"
const DEFAULT_OPT_TOL = BigFloat(sqrt(eps(Float64)))

function _try_optimized_rule(rule;
                             solver=:str,
                             maxiters::Integer=120,
                             opt_tol::Real=DEFAULT_OPT_TOL,
                             show_trace::Bool=false,
                             solver_kwargs...)
  try
    ocqr = optimize(rule; solver, maxiters, show_trace, solver_kwargs...).rule
    oqr = expand(ocqr)
    @assert testWeights(oqr; tol=opt_tol)
    @assert testQuadratureRule(oqr; tol=opt_tol)
    optimized = hasWeights(rule) ? ocqr : withoutWeights(ocqr)
    return (
      ok = true,
      solver = solver,
      rule = optimized,
      accuracy = quadratureAccuracy(oqr),
      error = nothing,
    )
  catch err
    return (
      ok = false,
      solver = solver,
      rule = nothing,
      accuracy = big(Inf),
      error = err,
    )
  end
end

# Optimize a rule file if its error is larger than `accuracy_threshold`. If the result is the same rule up to the rounding
# of the published numbers, it replaces the file, see `replace_rule`. A rule with the status `published` is only replaced with
# `replace_published=true`. All other results are written to `<reference>/<domain>/` in the directory `candidate_dir`, if this is given.
function optimize_rule_file(path::AbstractString;
                            candidate_dir::Union{Nothing,AbstractString}=nothing,
                            work_T::Type{<:Real}=BigFloat,
                            accuracy_threshold::Real=DEFAULT_ACCURACY_THRESHOLD,
                            maxiters::Integer=120,
                            max_change::Union{Nothing,Real}=nothing,
                            replace_published::Bool=false,
                            dry_run::Bool=false,
                            opt_tol::Union{Nothing,Real}=nothing,
                            digits::Integer=33,
                            show_trace::Bool=false)
  record, original = readRule(work_T, path)
  opt_tol = isnothing(opt_tol) ? sqrt(eps(work_T)) : opt_tol
  original_accuracy = BigFloat(quadratureAccuracy(expand(original)))

  if original_accuracy <= BigFloat(accuracy_threshold)
    return (
      path = path,
      skipped = true,
      reason = :accuracy_ok,
      original_accuracy = original_accuracy,
      final_accuracy = original_accuracy,
      solver = nothing,
      action = :skip,
      output = path,
      attempts = NamedTuple[],
    )
  end

  attempted = NamedTuple[]

  boundary_tol = rounding_change(published_digits(record))
  str_result = _try_optimized_rule(original;
    solver = :str,
    maxiters,
    boundary_tol,
    opt_tol,
    show_trace)
  attempted = vcat(attempted, [str_result])

  best = str_result
  if !str_result.ok || !(str_result.accuracy < original_accuracy)
    tr_result = _try_optimized_rule(original;
      solver = :tr,
      maxiters,
      boundary_tol,
      opt_tol,
      show_trace)
    attempted = vcat(attempted, [tr_result])
    if tr_result.ok && tr_result.accuracy < min(original_accuracy, str_result.accuracy)
      best = tr_result
    end
  end

  if !best.ok || !(best.accuracy < original_accuracy)
    return (
      path = path,
      skipped = false,
      reason = :not_improved,
      original_accuracy = original_accuracy,
      final_accuracy = original_accuracy,
      solver = nothing,
      action = :skip,
      output = path,
      attempts = attempted,
    )
  end

  # The optimized rule has no weights if the file has none.
  rule = CompactQuadratureRule(BigFloat, best.rule)
  note = refinement_note(record, rule_change(CompactQuadratureRule(BigFloat, original), rule))
  new_record = RuleRecord(record, rule; status="refined", note, digits)
  result = replace_rule(path, new_record, rule; max_change, replace_published, dry_run)
  action, reason, output = :overwrite, "", String(path)
  if !result.ok
    action, reason, output = :candidate, result.reason, nothing
    if !isnothing(candidate_dir)
      target = joinpath(candidate_dir, rule_path(path))
      result = replace_rule(path, new_record, rule; target, dry_run)
      result.ok ? (output = target) : (reason = result.reason)
    end
  end

  return (
    path = path,
    skipped = false,
    reason = :improved,
    original_accuracy = original_accuracy,
    final_accuracy = best.accuracy,
    solver = best.solver,
    action = action,
    close_reason = reason,
    output = output,
    attempts = attempted,
  )
end

function optimize_rules(dir::AbstractString=joinpath(@__DIR__, "compact");
                        candidate_dir::Union{Nothing,AbstractString}=nothing,
                        work_T::Type{<:Real}=BigFloat,
                        accuracy_threshold::Real=DEFAULT_ACCURACY_THRESHOLD,
                        maxiters::Integer=120,
                        max_change::Union{Nothing,Real}=nothing,
                        replace_published::Bool=false,
                        dry_run::Bool=false,
                        opt_tol::Union{Nothing,Real}=nothing,
                        digits::Integer=33,
                        show_trace::Bool=false)
  opt_tol = isnothing(opt_tol) ? sqrt(eps(work_T)) : opt_tol
  candidates = sort(_low_accuracy_rules(dir, accuracy_threshold); by = x -> (x.degree, 1-x.accuracy, x.path))

  results = NamedTuple[]
  println("Candidates above accuracy threshold: $(length(candidates))")
  for candidate in candidates
    path = candidate.path
    println(path)
    result = optimize_rule_file(path;
      work_T,
      accuracy_threshold,
      maxiters,
      max_change,
      replace_published,
      dry_run,
      opt_tol,
      digits,
      candidate_dir,
      show_trace)
    results = vcat(results, [result])

    if result.action == :overwrite
      println(@sprintf("OVERWRITE %s  %.3e -> %.3e  [%s]",
        relpath(path, pwd()), Float64(result.original_accuracy), Float64(result.final_accuracy), string(result.solver)))
    elseif result.action == :candidate
      println(@sprintf("CANDIDATE %s  %.3e -> %.3e  [%s] -> %s  (%s)",
        relpath(path, pwd()), Float64(result.original_accuracy), Float64(result.final_accuracy), string(result.solver), something(result.output, "not written"), result.close_reason))
    elseif result.reason == :accuracy_ok
      println(@sprintf("SKIP      %s  %.3e", relpath(path, pwd()), Float64(result.original_accuracy)))
    else
      println(@sprintf("NOCHANGE  %s  %.3e", relpath(path, pwd()), Float64(result.original_accuracy)))
      for attempt in result.attempts
        if !attempt.ok
          println("  $(attempt.solver): ERROR $(sprint(showerror, attempt.error))")
        else
          println(@sprintf("  %s: %.3e", string(attempt.solver), Float64(attempt.accuracy)))
        end
      end
    end
  end
  return results
end

function _low_accuracy_rules(dir::AbstractString, accuracy_threshold::Real)
  rules = NamedTuple[]
  for (root, _, files) in Filesystem.walkdir(dir), file in sort(files)
    endswith(file, ".yml") || continue
    path = joinpath(root, file)
    record, rule = readRule(path)
    accuracy = something(record.accuracy, Inf)   # not known in files of version 1
    accuracy > accuracy_threshold && push!(rules, (path = path, accuracy = accuracy, degree = rule.degree))
  end
  return rules
end

low_accuracy_rule_files(dir::AbstractString=joinpath(@__DIR__, "compact"); accuracy_threshold::Real=DEFAULT_ACCURACY_THRESHOLD) =
  [rule.path for rule in sort(_low_accuracy_rules(dir, accuracy_threshold); by = x -> (x.accuracy, x.path), rev = true)]

if abspath(PROGRAM_FILE) == @__FILE__
  if isempty(ARGS)
    optimize_rules()
  else
    for path in ARGS
      optimize_rule_file(path)
    end
  end
end
