# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Test
include(joinpath(@__DIR__, "..", "rules", "roots.jl"))

# `rules/compact` contains only rule files of version 2. The numbers of the sources, papers and the
# scripts that convert them are not in the repository, but in the ignored directory `rules/data/<Key>/`. The same holds for the rules in
# `rules/external/compact`, if they are available.
@testset "Files of the database" for root in rule_roots()
  files = [joinpath(dir, f) for (dir, _, fs) in walkdir(root) for f in fs]
  @test length(files) > 90
  @test all(endswith(".yml"), files)

  # the computation of quality and accuracy takes minutes, see rules/validate.jl
  problems = Dict(file => validateRule(file; verify=false) for file in files)
  filter!(!isempty ∘ last, problems)
  isempty(problems) || @info "Rule files with problems" problems
  @test isempty(problems)

  # the name of a file is <reference>/<domain>/<degree>-<points>[-<variant>].yml
  wrong_names = filter(files) do file
    record, rule = readRule(file)
    npoints = sum(block -> multiplicity(block.kind), eachorbit(rule))
    prefix = joinpath(record.reference, string(Symbol(rule.domain)), "$(rule.degree)-$(npoints)")
    !occursin(r"^(-[a-z0-9]+)*\.yml$", chopprefix(relpath(file, root), prefix))
  end
  @test isempty(wrong_names)
end
