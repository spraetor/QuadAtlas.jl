# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

module ValidateTests
using QuadAtlas
using Test
include(joinpath(@__DIR__, "..", "rules", "validate.jl"))

# Which rules are verified by the workflow for the rule files
@testset "Selection of the rules to verify" begin
  file(id) = joinpath(@__DIR__, "..", "rules", "compact", split(id, "/")...) * ".yml"
  small, large = file("WV15/triangle/5-7"), file("WHZ26/tetrahedron/40-3815")
  @test !is_large_rule(small) && is_large_rule(large)
  @test !is_large_rule(file("WHZ26/triangle/50-448")) && is_large_rule(file("WHZ26/triangle/84-1261"))
  @test !is_large_rule(file("LJ75/triangle/8-16-ni")) && !is_large_rule("triangle/other.yml")
  # only a small part of the rules is large
  files = rule_files([first(rule_roots())])
  @test 0 < count(is_large_rule, files) < length(files) / 4

  @test needs_verification(small, Set{String}()) && !needs_verification(large, Set{String}())
  @test needs_verification(large, Set([realpath(large)])) && needs_verification(large, nothing)

  quiet(args...) = redirect_stdout(() -> main(collect(args)), devnull)
  @test quiet(small) && quiet("--no-verify", large)
  @test_throws "unknown option --other" quiet("--other", small)

  # the parts contain each file once
  @test sort!(reduce(vcat, [part_of(1:10, "$k/4") for k in 1:4])) == 1:10 && part_of(1:10, "2/4") == [2, 6, 10]
  @test isempty(part_of([1], "2/2"))
  @test_throws "no part 5/4" part_of(1:10, "5/4")
  @test_throws "of the form" part_of(1:10, "5")

  # a wrong accuracy is found, but not with --no-verify
  mktempdir() do dir
    wrong = joinpath(mkpath(joinpath(dir, "triangle")), "5-7.yml")
    write(wrong, replace(read(small, String), r"value: '[^']*'" => "value: '1.1e-30'"))
    @test !quiet(wrong) && quiet("--no-verify", wrong)
  end

  # the files that differ from a commit
  if !isnothing(Sys.which("git"))
    mktempdir() do dir
      git(args...) = run(pipeline(`git -C $dir -c user.name=test -c user.email=test@example.org $(collect(args))`; stdout=devnull, stderr=devnull))
      git("init"); foreach(name -> write(joinpath(dir, name), "1"), ("a", "b", "c"))
      git("add", "."); git("commit", "-m", "test")
      write(joinpath(dir, "b"), "2"); write(joinpath(dir, "d"), "1"); rm(joinpath(dir, "c"))
      @test changed_files("HEAD", dir) == Set(realpath.(joinpath.(dir, ["b", "d"])))
    end
  end
end
end
