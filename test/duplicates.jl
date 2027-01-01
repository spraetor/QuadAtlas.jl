# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

module DuplicatesTests
using QuadAtlas
using Random: MersenneTwister, shuffle
using Test
include(joinpath(@__DIR__, "..", "rules", "duplicates.jl"))

# An entry as it is made by `read_entry`, for points and weights that are not in a file
function entry(id, Ω, points, weights; original=String[])
  points, weights = [BigFloat.(x) for x in points], BigFloat.(weights) ./ sum(weights)
  record = (reference = String(first(split(id, "/"))), original)
  return (; id, record, domain = Ω, points, weights, signature = signature(Ω, points, weights))
end

@testset "Duplicate rules" begin
  orders = [Line() => 2, Triangle() => 6, Quadrilateral() => 8, Tetrahedron() => 24, Hexahedron() => 48, Prism() => 12, Pyramid() => 8]
  @test all(length(symmetries(Ω)) == n for (Ω, n) in orders)

  rng = MersenneTwister(1)
  @testset "$Ω" for (Ω, _) in orders[2:end]
    V = [BigFloat.(collect(v)) for v in ReferenceElement(Ω).coordinates]
    points = [sum(t .* V) / sum(t) for t in (rand(rng, BigFloat, length(V)) for _ in 1:5)]
    weights = rand(rng, BigFloat, 5)
    a = entry("A/x/1-5", Ω, points, weights)

    # the same rule with other numbers of the vertices and another order of the points
    for (A, b) in rand(rng, symmetries(Ω), 3)
      order = shuffle(rng, 1:5)
      c = entry("B/x/1-5", Ω, [A * x + b for x in points[order]], weights[order])
      @test signature_distance(a, c) < 1e-70 && rule_distance(a, c) < 1e-70 && same_rule(a, c)
    end

    # a changed point or weight
    moved = entry("B/x/1-5", Ω, [points[1:4]; [points[5] .* (1 + big"1e-9")]], weights)
    @test !same_rule(a, moved) && length(group_rules([a, moved])[1]) == 2 && length(group_rules([a, moved])[2]) == 1
    @test !same_rule(a, entry("B/x/1-5", Ω, points, reverse(weights)))

    # one point is replaced by its image: the signature is the same, but not the rule
    A, b = first((A, b) for (A, b) in symmetries(Ω) if maximum(abs, A * points[1] + b - points[1]) > 0.01)
    mirrored = entry("B/x/1-5", Ω, [[A * points[1] + b]; points[2:5]], weights)
    @test signature_distance(a, mirrored) < 1e-70 && !same_rule(a, mirrored)
  end
end

@testset "Credits" begin
  x, y = [[0, 0]], [[-0.5, -0.2]]
  rule(id, points=x; kwargs...) = entry(id, Triangle(), points, [1]; kwargs...)
  years = Dict("Old" => 1950, "Mid" => 1980, "New" => 2020, "None" => nothing)
  credit(rule, first...) = (; rule, first = collect(String, first), evidence = "")
  problems(entries, credits) = check_credits(first(group_rules(entries)), credits, years)

  both = [rule("New/t/1"), rule("Mid/t/1")]
  @test occursin("oldest of these sources is Mid", only(problems(both, [])))
  @test isempty(problems([rule("New/t/1"; original=["Mid"]), rule("Mid/t/1")], [credit("Mid/t/1", "Mid")]))
  @test isempty(problems([rule("New/t/1"; original=["Old"]), rule("Mid/t/1"; original=["Old"])], [credit("New/t/1", "Old")]))
  @test occursin("New/t/1: original is [], but", only(problems(both, [credit("Mid/t/1", "Mid")])))
  @test any(contains("Mid is older than the credited New"), problems(both, [credit("Mid/t/1", "New")]))
  @test any(contains("already has a credit"), problems(both, [credit("Mid/t/1", "Mid"), credit("New/t/1", "Mid")]))

  single = [rule("New/t/1"), rule("New/t/2", y)]
  @test isempty(problems(single, []))
  @test occursin("needs a credit", only(problems([rule("New/t/1"; original=["Old"])], [])))
  @test occursin("no such file", only(problems(single, [credit("New/t/3", "New")])))
  @test any(contains("X is not in references.bib"), problems(single, [credit("New/t/1", "X")]))

  mktempdir() do dir
    file = joinpath(dir, "credits.yml")
    write(file, "- rule: 'a'\n  first: ['b']\n  evidence: 'c'\n- rule: 'a'\n  first: 'b'\n  evidence: 'c'\n- rule: 'a'\n")
    credits, errors = read_credits([file])
    @test length(credits) == 1 && length(errors) == 2
    write(file, "# empty\n")
    @test read_credits([file]) == (credits[1:0], String[])
  end
end

# The rules and credits of this repository, and of `rules/external`, if available
@testset "Credits of the database" begin
  @test main(String[])
end
end
