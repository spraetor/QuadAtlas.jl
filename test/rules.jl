# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using QuadAtlas: BROKEN_RULE_ACCURACY, _is_broken
using Test
include(joinpath(@__DIR__, "..", "rules", "roots.jl"))

# A rule is wrong if and only if it has the status "broken". Such rules are not exported (see
# `generate`). The quality and the accuracy in the files are checked by `rules/validate.jl`.
@testset "Compact rules" begin
  for root in rule_roots(), (dir, _, files) in walkdir(root), file in files
    record, rule = readRule(joinpath(dir, file))
    qr = expand(rule)
    @test _is_broken(quadratureAccuracy(qr)) == (record.status == "broken")
    record.status == "broken" || @test testWeights(qr; tol=BROKEN_RULE_ACCURACY * volume(qr.ref))
  end
end
