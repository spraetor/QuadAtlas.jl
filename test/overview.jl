# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Test

@testset "Overview with one row for each rule" begin
  mktempdir() do dir
    for f in ("WV15/triangle/5-7", "WX03/triangle/5-7", "WV15/triangle/14-42", "WV15/triangle/18-67", "WV15/pyramid/4-10")
      target = joinpath(dir, "rules", f * ".yml")
      mkpath(dirname(target))
      cp(joinpath(@__DIR__, "..", "rules", "compact", f * ".yml"), target)
    end
    page(name) = filter(startswith(r"\| \d"), readlines(joinpath(dir, "out", name)))
    redirect_stdout(() -> generate_rule_overview(joinpath(dir, "rules"), joinpath(dir, "out")), devnull)
    rows = page("triangle.md")
    @test length(rows) == 3
    # the sources are sorted by their year
    @test occursin(r"\| \[Rad48\]\(@cite\) \| \[WX03\]\(@cite\) \(.*\), \[WV15\]\(@cite\) \(.*\) \|$", rows[1])
    @test occursin("| [Dun85b](@cite) | [WV15](@cite) (", rows[2])
    @test occursin("| [WV15](@cite) | [WV15](@cite) (", rows[3])   # no credit
    @test occursin("| [KYM13b](@cite) |", only(page("pyramid.md")))
    @test occursin("[Triangle](triangle.md): 3 rules in 4 files", read(joinpath(dir, "out", "index.md"), String))

    # without credits, the oldest source is used
    redirect_stdout(() -> generate_rule_overview([joinpath(dir, "rules")], joinpath(dir, "out"); credits=String[]), devnull)
    @test occursin("| [WX03](@cite) | [WX03](@cite) (", page("triangle.md")[1])
  end
end
