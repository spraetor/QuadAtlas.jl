# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

module SourcesTests
using Test
include(joinpath(@__DIR__, "..", "rules", "sources.jl"))

@testset "Source inventory" begin
  sources, problems = check_sources()
  @test problems == String[]
  @test length(sources) >= 10

  dois = _publication_dois(joinpath(@__DIR__, "..", "references.bib"))
  source = only(filter(source -> source["key"] == "WV15", sources))
  changed(pairs...) = merge(source, Dict{Any,Any}(pairs...))
  entry_problems(pairs...) = check_entry(changed(pairs...), dois)
  @test isempty(entry_problems())
  @test entry_problems("decision" => "maybe") == ["unknown decision maybe"]
  @test entry_problems("conditions" => []) == ["the conditions are missing"]
  @test entry_problems("notice" => "") == ["the notice is missing"]
  @test entry_problems("terms" => nothing) == ["conditions, but no terms"]
  @test entry_problems("doi" => "10.1/1") == ["the doi is not the one in references.bib"]
  @test entry_problems("key" => "Unknown") == ["not in references.bib"]
  @test entry_problems("sha256" => "1") == ["sha256 is not a checksum"]
  @test entry_problems("date" => "today") == ["date is not of the form 2027-01-31"]
  @test entry_problems("licence" => "MIT") == ["unknown fields: licence"]
  @test check_entry(delete!(changed(), "basis"), dois) == ["missing fields: basis"]
  @test entry_problems("exceptions" => [Dict("rule" => "XG10/triangle/1-1", "decision" => "excluded", "basis" => "test")]) ==
    ["the exception XG10/triangle/1-1 is of another source"]

  mktempdir() do dir
    for name in ("1-1", "2-3")
      mkpath(joinpath(dir, "rules", "WV15", "triangle")); touch(joinpath(dir, "rules", "WV15", "triangle", "$name.yml"))
    end
    rule_problems(pairs...; public=true) = check_rules([changed("rules" => 2, pairs...)], joinpath(dir, "rules"); public)
    @test isempty(rule_problems())
    @test length(rule_problems("decision" => "pending")) == 2 && isempty(rule_problems("decision" => "pending"; public=false))
    @test length(rule_problems("decision" => "excluded"; public=false)) == 2
    @test rule_problems("rules" => 3) == ["WV15: 2 rules, but the inventory has 3. Review the source again"]
    # the decision for a single rule
    exception(rule, decision) = "exceptions" => [Dict("rule" => "WV15/triangle/$rule", "decision" => decision, "basis" => "test")]
    @test rule_problems(exception("2-3", "pending")) == ["WV15/triangle/2-3: in the public collection, but the decision is pending"]
    @test isempty(rule_problems("decision" => "pending", "rules" => 2, exception("2-3", "allowed"); public=false))
    @test rule_problems(exception("9-9", "allowed")) == ["WV15/triangle/9-9: there is an exception, but no such file"]
    @test check_rules(empty(sources), joinpath(dir, "rules"); public=true) == ["WV15: no entry in the inventory"]

    # rule files in other directories, in the formats of both versions
    data = mkpath(joinpath(dir, "data", "old"))
    write(joinpath(data, "a.yml"), "reference: WV15\ndegree: 1\n"); write(joinpath(data, "b.yml"), "source:\n  reference: 'WV15'\n")
    @test isempty(check_examples([source], joinpath(dir, "data")))
    @test sort(check_examples([changed("decision" => "pending")], joinpath(dir, "data"))) ==
      ["$(joinpath("old", name)): the decision for WV15 is pending" for name in ("a.yml", "b.yml")]
    @test length(check_examples(empty(sources), joinpath(dir, "data"))) == 2

    reuse, notice = joinpath(dir, "REUSE.toml"), joinpath(dir, "LICENSE-DATA.md")
    write(reuse, "[[annotations]]\npath = ['rules/WV15/**']\nSPDX-License-Identifier = 'MIT'\n")
    @test isempty(check_reuse([changed("marked_as" => "MIT")], reuse, ("rules/",)))
    @test only(check_reuse([source], reuse, ("rules/",))) == "rules/WV15/**: MIT in REUSE.toml, but $(source["marked_as"]) in the inventory"
    @test only(check_reuse([source], reuse, ("other/",))) == "other/WV15/**: nothing in REUSE.toml, but $(source["marked_as"]) in the inventory"
    write(notice, "## A\n| `WV15` | 2 | `MIT` |\n## B\n| `XG10` | 4 | `MIT` |\n")
    notice_problems(pairs...; section="A") = check_notice([changed("rules" => 2, "marked_as" => "MIT", pairs...)], notice, section; marked=true)
    @test isempty(notice_problems())
    @test notice_problems("rules" => 3) == ["WV15: 2 rules in LICENSE-DATA.md, but 3 in the inventory"]
    @test length(notice_problems("marked_as" => "CC0-1.0")) == 1
    @test notice_problems(; section="B") == ["WV15: not in LICENSE-DATA.md", "XG10: in LICENSE-DATA.md, but without rules in the inventory"]

    # the checksums of one file and of several files
    write(joinpath(dir, "a"), "abc"); mkpath(joinpath(dir, "b")); write(joinpath(dir, "b", "c"), "abc")
    abc = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    @test source_checksum(["a"], dir) == source_checksum(["b"], dir) == abc
    @test source_checksum(["b", "a"], dir) == bytes2hex(sha256("$abc  a\n$abc  b/c\n"))
    @test isnothing(source_checksum(["d"], dir))
    @test isempty(check_files([changed("files" => ["a"], "sha256" => abc)], dir))
    @test check_files([changed("files" => ["a"])], dir) == ["WV15: the source files have changed. Review the source again"]
    write(joinpath(dir, "b", ".hidden"), "x")
    @test source_checksum(["b"], dir) == abc
  end
end
end
