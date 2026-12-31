# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Compare the bases for the moment equations on all rules of the database in Float64:
#
#   julia --project=rules rules/bench/basis_compare.jl
#
# For each domain and range of degrees, the table contains the largest value over all rules of
# - error:  the largest error of a basis function
# - scaled: the largest error relative to the size of the sum
# - cond:   the condition number of the matrix for the orbit weights
# - weights: the error of the computed orbit weights, relative to the stored ones
# and the sum of the times to compute the matrices. Rules that are wrong are listed separately.

using QuadAtlas
using QuadAtlas: orbit_moments
using LinearAlgebra: cond
using Printf: @printf

function compare(cqr, B)
  qr = expand(cqr)
  basis = B(cqr.domain, cqr.degree)
  orbit_moments(basis, eachorbit(cqr))
  time = @elapsed A = orbit_moments(basis, eachorbit(cqr))
  w = orbitWeights(cqr)
  return (error = quadratureAccuracy(qr; basis), scaled = quadratureAccuracy(qr; basis, metric=:scaled), cond = cond(A),
    weights = maximum(abs, getCompactWeights(cqr; basis) - w) / maximum(abs, w), time = time)
end

function main(root=joinpath(@__DIR__, "..", "compact"))
  results = Dict{Any,Vector{Any}}()
  for (dir, _, files) in walkdir(root), file in files
    endswith(file, ".yml") || continue
    cqr = last(readRule(joinpath(dir, file)))
    legacy, modal = compare(cqr, JacobiPolySet), compare(cqr, ModalPolySet)
    if legacy.scaled > 1e-8 || modal.scaled > 1e-8
      @printf("wrong: %-60s scaled error %.1e (Jacobi) %.1e (modal)\n", relpath(joinpath(dir, file), root), legacy.scaled, modal.scaled)
      continue
    end
    range = (cqr.degree - 1) ÷ 10
    push!(get!(results, (string(nameof(typeof(cqr.domain))), range), []), (legacy, modal))
  end

  println("\ndomain        degree  rules  basis     error    scaled     cond   weights    time")
  for (key, rows) in sort!(collect(results); by=first), (i, name) in enumerate(("Jacobi", "modal"))
    m(f) = maximum(f(row[i]) for row in rows)
    @printf("%-13s %2d-%-3d  %5d  %-6s  %.1e  %.1e  %.1e  %.1e  %6.3fs\n", key[1], 10key[2]+1, 10key[2]+10, length(rows), name,
      m(r -> r.error), m(r -> r.scaled), m(r -> r.cond), m(r -> r.weights), sum(row[i].time for row in rows))
  end
end

main()
