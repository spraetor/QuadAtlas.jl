# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Test
include(joinpath(@__DIR__, "..", "rules", "roots.jl"))

# Detect the orbits of every rule in the database from its expanded points and weights. The
# result must describe the same rule with at most as many orbits as are stored. It can have
# fewer orbits, if a rule has more symmetry than the stored orbits show. Such rules are
# reported, but they are not an error.
#
# Large rules are only tested with QUADATLAS_LARGE_RULES=1, see .github/workflows/Generated.yml.
const LARGE_RULES = get(ENV, "QUADATLAS_LARGE_RULES", "0") == "1"
@testset "Orbit detection for all rules ($T)" for T in (Float64, BigFloat), root in rule_roots()
  failed, larger = String[], String[]
  for (dir, _, fs) in walkdir(root), f in fs
    endswith(f, ".yml") && (LARGE_RULES || !is_large_rule(joinpath(dir, f))) || continue
    file = relpath(joinpath(dir, f), root)
    cqr = last(readRule(T, joinpath(dir, f)))
    qr = expand(cqr)
    cqr2 = compact(qr)
    qr2 = expand(cqr2)
    # each point of one rule belongs to another point of the other rule
    same = QuadAtlas._rule_distance(qr, qr2) <= 1e-9

    kinds, kinds2 = [[block.kind for block in eachorbit(c)] for c in (cqr, cqr2)]
    kinds == kinds2 || push!(larger, file)
    (same && length(kinds2) <= length(kinds)) || push!(failed, file)
  end
  isempty(larger) || @info "$(length(larger)) rules have more symmetry than their stored orbits show ($T)" sort(larger)
  @test isempty(failed)
end
