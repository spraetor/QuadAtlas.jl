# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

module PublishedTests
using QuadAtlas
using Test
include(joinpath(@__DIR__, "..", "rules", "compare_published.jl"))

@testset "Published numbers" begin
  root = first(rule_roots())
  files = [joinpath(dir, f) for (dir, _, fs) in walkdir(PUBLISHED_RULES) for f in fs]
  @test length(files) > 100 && all(endswith(".yml"), files)
  @test all(file -> isempty(validateRule(file; verify=false)), files)
  @test all(file -> first(readRule(file)).status in ("published", "broken"), files)

  # every rule is the one of its source
  @test compare_published() == String[]

  name = joinpath("TWB05", "triangle", "7-15.yml")
  record, rule = readRule(BigFloat, joinpath(root, name))
  printed_record, printed = readRule(BigFloat, joinpath(PUBLISHED_RULES, name))
  difference(rule; kwargs...) = published_difference(RuleRecord(record, rule; kwargs...), rule, printed_record, printed)
  change(f; weight=identity) = CompactQuadratureRule(rule.domain, rule.degree,
    [OrbitBlock(b.kind, i == 1 ? f.(b.params) : b.params, i == 1 ? weight(b.weight) : b.weight) for (i, b) in enumerate(eachorbit(rule))])
  @test isnothing(difference(rule))
  @test occursin("is larger than", difference(change(x -> x + big"1e-8"; weight=identity); status="broken", note="test"))
  @test occursin("is larger than", difference(change(identity; weight = w -> w + big"1e-8"); status="broken", note="test"))
  @test isnothing(difference(change(identity; weight = w -> w + big"1e-9"); status="corrected", note="test"))
  @test difference(CompactQuadratureRule(rule.domain, 6, eachorbit(rule))) == "another reference, domain or degree"
  @test difference(CompactQuadratureRule(rule.domain, 7, reverse(collect(eachorbit(rule))))) == "other orbits"

  mktempdir() do dir
    a, b = mkpath(joinpath(dir, "a")), mkpath(joinpath(dir, "b"))
    cp(joinpath(root, name), joinpath(a, "1.yml")); cp(joinpath(root, name), joinpath(b, "2.yml"))
    @test compare_published(a, b) == ["1.yml: no published numbers", "2.yml: only the published numbers"]
  end
end

# The misprint in Table 5 of XG10: one weight is too large by the factor 2√2
@testset "XG10 5-13" begin
  name = joinpath("XG10", "hexahedron", "5-13.yml")
  printed_record, printed = readRule(BigFloat, joinpath(PUBLISHED_RULES, name))
  record, rule = readRule(BigFloat, joinpath(first(rule_roots()), name))
  @test printed_record.status == "broken" && record.status == "corrected" && record.quality == "PI"
  ratios = orbitWeights(printed) ./ orbitWeights(rule)
  @test count(r -> abs(r - 1) < 1e-14, ratios) == 11 && count(r -> abs(r - 2sqrt(big(2))) < 1e-13, ratios) == 2
end
end
