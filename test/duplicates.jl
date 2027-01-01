# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

module DuplicatesTests
using QuadAtlas
using Random: MersenneTwister, shuffle
using Test
using QuadAtlas: _credit_table, _first_publications, _rule_distance, _same_rule, _signature_distance, _symmetries
include(joinpath(@__DIR__, "..", "rules", "duplicates.jl"))

# An entry for points and weights that are not in a file
entry(id, Ω, points, weights; degree=1, original=String[]) =
  RuleEntry(id, RuleRecord(; reference=String(first(split(id, "/"))), original, quality="PI", digits=16), Ω, degree, points, weights)

@testset "Duplicate rules" begin
  orders = [Line() => 2, Triangle() => 6, Quadrilateral() => 8, Tetrahedron() => 24, Hexahedron() => 48, Prism() => 12, Pyramid() => 8]
  @test all(length(_symmetries(Ω)) == n for (Ω, n) in orders)

  rng = MersenneTwister(1)
  @testset "$Ω" for (Ω, _) in orders[2:end]
    V = [BigFloat.(collect(v)) for v in ReferenceElement(Ω).coordinates]
    points = [sum(t .* V) / sum(t) for t in (rand(rng, BigFloat, length(V)) for _ in 1:5)]
    weights = rand(rng, BigFloat, 5)
    a = entry("A/x/1-5", Ω, points, weights)

    # the same rule with other numbers of the vertices and another order of the points
    for (A, b) in rand(rng, _symmetries(Ω), 3)
      order = shuffle(rng, 1:5)
      c = entry("B/x/1-5", Ω, [A * x + b for x in points[order]], weights[order])
      @test _signature_distance(a, c) < 1e-70 && _rule_distance(a, c) < 1e-70 && _same_rule(a, c)
    end

    # a changed point or weight
    moved = entry("B/x/1-5", Ω, [points[1:4]; [points[5] .* (1 + big"1e-9")]], weights)
    @test !_same_rule(a, moved) && length(_group_rules([a, moved])[1]) == 2 && length(_group_rules([a, moved])[2]) == 1
    @test !_same_rule(a, entry("B/x/1-5", Ω, points, reverse(weights)))

    # one point is replaced by its image: the signature is the same, but not the rule
    A, b = first((A, b) for (A, b) in _symmetries(Ω) if maximum(abs, A * points[1] + b - points[1]) > 0.01)
    mirrored = entry("B/x/1-5", Ω, [[A * points[1] + b]; points[2:5]], weights)
    @test _signature_distance(a, mirrored) < 1e-70 && !_same_rule(a, mirrored)
  end
end

@testset "Credits" begin
  x, y = [[0, 0]], [[-0.5, -0.2]]
  rule(id, points=x; kwargs...) = entry(id, Triangle(), points, [1]; kwargs...)
  years = Dict("Old" => 1950, "Mid" => 1980, "New" => 2020, "None" => nothing)
  credit(rule, first...) = (; rule, first = collect(String, first), evidence = "")
  problems(entries, credits) = check_credits(first(_group_rules(entries)), credits, years)

  both = [rule("New/t/1"), rule("Mid/t/1")]
  @test occursin("oldest of these sources is Mid", only(problems(both, [])))
  @test isempty(problems(both, [credit("Mid/t/1", "Mid")]))
  @test isempty(problems(both, [credit("New/t/1", "Old")]))
  @test occursin("New/t/1: remove the field original", only(problems([rule("New/t/1"; original=["Old"])], [credit("New/t/1", "Old")])))
  @test occursin("different degrees", only(problems([both; rule("Mid/t/2"; degree=2)], [credit("Mid/t/1", "Mid")])))
  @test any(contains("Mid is older than the credited New"), problems(both, [credit("Mid/t/1", "New")]))
  @test any(contains("already has a credit"), problems(both, [credit("Mid/t/1", "Mid"), credit("New/t/1", "Mid")]))

  single = [rule("New/t/1"), rule("New/t/2", y)]
  @test isempty(problems(single, []))
  @test occursin("no such file", only(problems(single, [credit("New/t/3", "New")])))
  @test any(contains("X is not in references.bib"), problems(single, [credit("New/t/1", "X")]))

  mktempdir() do dir
    file = joinpath(dir, "credits.yml")
    write(file, "- rule: 'a'\n  first: ['b']\n  evidence: 'c'\n- rule: 'a'\n  first: 'b'\n  evidence: 'c'\n- rule: 'a'\n")
    credits, errors = _read_credits([file])
    @test length(credits) == 1 && length(errors) == 2
    write(file, "# empty\n")
    @test _read_credits([file]) == (credits[1:0], String[])
  end
end

# A rule from any other place gets the credit of the same rule in the database
@testset "Credits of a rule" begin
  file(id) = joinpath(@__DIR__, "..", "rules", "compact", id * ".yml")
  table = _credit_table([joinpath(@__DIR__, "..", "rules", "credits.yml")])
  other(id; kwargs...) = ((record, rule) = readRule(BigFloat, file(id)); RuleEntry("other", RuleRecord(record, rule; kwargs...), rule))
  @test _first_publications(other("WV15/triangle/14-42"), table) == ["Dun85b"]
  @test _first_publications(other("WV15/triangle/14-42"; original=["WV15"]), table) == ["Dun85b"]
  @test _first_publications(other("WV15/triangle/18-67"; original=["X"]), table) == ["X"]
  @test _first_publications(other("WV15/triangle/18-67"), table[1:0]) == String[]

  mktempdir() do dir
    credits = joinpath(dir, "credits.yml")
    write(credits, "- rule: 'A/triangle/1-1'\n  first: ['b']\n  evidence: 'c'\n")
    @test_throws r"A/triangle/1-1, but no such file" _credit_table([credits])
    write(credits, "- rule: 'A/triangle/1-1'\n")
    @test_throws ArgumentError _credit_table([credits])
  end
end

# The rules and credits of this repository, and of `rules/external`, if available
@testset "Credits of the database" begin
  @test main(String[])
end
end
