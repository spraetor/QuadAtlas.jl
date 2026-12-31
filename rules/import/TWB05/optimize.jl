# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Optimize the rules on the triangle by Taylor, Wingate and Bos [TWB05].
#
# Input:  the rule files in rules/compact/TWB05/triangle, converted from the tables of
#         the paper.
# Output: `optimize_twb05_rules()` optimizes all rules in place;
#         `optimize_twb05_rules(dir_in, dir_out)` writes to another directory.
#
#   julia --project=rules -L rules/import/TWB05/optimize.jl
#   julia> optimize_twb05_rules()

using QuadAtlas
using Base: Filesystem
using Printf: @sprintf

const TWB05_REFERENCE = "TWB05"
const TWB05_DIR = joinpath(@__DIR__, "..", "..", "compact", "TWB05", "triangle")
const OPT_TOL = sqrt(eps(Float64))

function optimize_twb05_rule(file_in::AbstractString, file_out::AbstractString=file_in;
                             maxiters::Integer=120, solver=:lm, solver_kwargs...)
  record, cqr = readRule(BigFloat, file_in)
  ocqr = optimize(cqr; show_trace = true, maxiters = maxiters,
                  solver = solver, solver_kwargs...)
  oqr = expand(ocqr)
  @assert testWeights(oqr; tol = OPT_TOL)
  @assert testQuadratureRule(oqr; tol = OPT_TOL)

  optimized = withWeights(ocqr, getCompactWeights(ocqr))
  writeRule(file_out, RuleRecord(record, optimized; status="refined", digits=33), optimized)
  return file_out
end

function optimize_twb05_rules(dir_in::AbstractString=TWB05_DIR, dir_out::AbstractString=dir_in;
                              maxiters::Integer=120, solver=:lm, solver_kwargs...)
  mkpath(dir_out)
  outputs = String[]
  failures = Pair{String,Any}[]
  for file in sort(filter(f -> endswith(f, ".yml"), readdir(dir_in; join=true)))
    outfile = joinpath(dir_out, basename(file))
    tmpfile = outfile * ".tmp"
    try
      println("Optimizing '$(basename(file))'")
      push!(outputs, optimize_twb05_rule(file, tmpfile;
                                         maxiters, solver, solver_kwargs...))
      Filesystem.mv(tmpfile, outfile; force=true)
    catch err
      isfile(tmpfile) && rm(tmpfile; force=true)
      push!(failures, file => err)
      println("Failed to optimize '$(basename(file))': $(sprint(showerror, err))")
    end
  end
  if !isempty(failures)
    println("\nOptimization failures:")
    for (file, err) in failures
      println(@sprintf("  %s: %s", basename(file), sprint(showerror, err)))
    end
  end
  return outputs
end
