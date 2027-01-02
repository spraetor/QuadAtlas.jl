# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

module CoverageTests
using Test
include(joinpath(@__DIR__, "..", "rules", "coverage.jl"))

index(rows...) = join([join(row, '\t') for row in (("id", "domain", "degree", "npoints", "quality", "symmetric", "status"), rows...)], '\n') * "\n"

@testset "Coverage of two collections" begin
  before = read_rules(index(
    ("a", "triangle", "2", "3", "PI", "true", "refined"),
    ("b", "triangle", "4", "6", "PI", "true", "refined"),
    ("c", "triangle", "5", "7", "PI", "true", "published"),
    ("d", "triangle", "6", "5", "PI", "false", "refined"),
    ("e", "triangle", "7", "5", "NI", "true", "refined"),
    ("f", "triangle", "8", "5", "PI", "true", "broken"),
    ("g", "prism", "2", "5", "PI", "", "refined")))
  @test [r.degree for r in before] == [2, 4, 5, 2]   # not asymmetric, negative or broken, but the symmetry on the prism is not known
  after = filter(r -> !(r.domain == "triangle" && r.degree in (4, 5)) && r.domain != "prism", before)
  push!(after, (domain="triangle", degree=4, npoints=9))
  table = coverage(before, after)
  @test table == [("prism", 1, 5, nothing), ("prism", 2, 5, nothing), ("triangle", 1, 3, 3), ("triangle", 2, 3, 3), ("triangle", 3, 6, 9),
    ("triangle", 4, 6, 9), ("triangle", 5, 7, nothing)]
  text = sprint(report, table)
  @test occursin("| triangle | 3 | 6 | 9 | +3 points |", text) && occursin("| triangle | 5 | 7 | – | lost |", text)
  @test occursin("3 degrees lost, 2 degrees with more points", text) && !occursin("| triangle | 1 |", text)
  @test occursin("| triangle | 1 | 3 | 3 |  |", sprint((io, x) -> report(io, x; all_degrees=true), table))

  # the index of the database is the same as itself
  file = joinpath(@__DIR__, "..", "rules", "index.tsv")
  @test redirect_stdout(() -> main(["--check", file, file]), devnull)
  @test !redirect_stderr(() -> main([file]), devnull)
end
end
