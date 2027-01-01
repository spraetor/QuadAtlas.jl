# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The scripts that replace rule files. They have functions with the same names, so each one needs its own module.
module RefineScript
  include(joinpath(@__DIR__, "..", "rules", "refine.jl"))
end
module OptimizeScript
  include(joinpath(@__DIR__, "..", "rules", "optimize.jl"))
end

module RuleScriptTests
using QuadAtlas
using Test
using ..RefineScript: refine_rule_file, replace_rule, rounding_change, published_digits, rule_change
using ..OptimizeScript: optimize_rule_file
include(joinpath(@__DIR__, "..", "rules", "roots.jl"))

const COMPACT = first(rule_roots())

# Copy a rule of the database to `dir`, with the same path below it
function copy_rule(dir, file; root=COMPACT)
  path = joinpath(dir, file)
  mkpath(dirname(path))
  cp(joinpath(root, file), path)
  chmod(path, 0o644)
  return path
end

# Write a rule of the database to `dir` with the 33 digits that are published
function published_rule(dir, file)
  path = joinpath(dir, file)
  mkpath(dirname(path))
  record, rule = readRule(BigFloat, joinpath(COMPACT, file))
  rounded = change(rule; params=(i, p) -> round.(p; sigdigits=33), weight=(i, w) -> round(w; sigdigits=33))
  writeRule(path, RuleRecord(record, rounded; status="published", digits=33, note=nothing), rounded)
  chmod(path, 0o644)
  return path
end

# A rule with other parameters and weights
change(rule; params=(i, p) -> p, weight=(i, w) -> w) = CompactQuadratureRule(rule.domain, rule.degree,
  [OrbitBlock(b.kind, params(i, b.params), weight(i, b.weight)) for (i, b) in enumerate(eachorbit(rule))])

# Call `f(path)` and check that the file is unchanged and no temporary file is left
function unchanged(f, path)
  text, files = read(path, String), readdir(dirname(path))
  result = f(path)
  @test read(path, String) == text && readdir(dirname(path)) == files
  return result
end

@testset "Replace rule files" begin
  @test rounding_change(17) ≈ 1e-16
  setprecision(BigFloat, 512) do
    mktempdir() do dir
      path = published_rule(dir, "WV15/pyramid/2-5.yml")
      record, rule = readRule(BigFloat, path)
      refined = refine(rule; tol=big"1e-75").rule
      new_record(new; kwargs...) = RuleRecord(record, new; status="refined", digits=64, kwargs...)
      refused(new; kwargs...) = unchanged(p -> replace_rule(p, new_record(new), new; replace_published=true, kwargs...), path)

      # another rule of the family
      moved = change(refined; params=(i, p) -> i == 1 ? p .+ big"1e-20" : p)
      @test occursin("error is not smaller", refused(moved).reason)
      @test occursin("change is larger", refused(refined; max_change=big"1e-40").reason)
      other = CompactQuadratureRule(rule.domain, 1, eachorbit(refined))
      @test occursin("another domain or degree", refused(other).reason)
      other = CompactQuadratureRule(rule.domain, rule.degree, reverse(eachorbit(refined))[1:1])
      @test !refused(other).ok

      # the rounded numbers decide: with 20 digits, the refined rule is worse than the file
      @test quadratureAccuracy(expand(refined)) < record.accuracy
      result = unchanged(p -> replace_rule(p, new_record(refined; digits=20), refined; replace_published=true), path)
      @test result.reason == "the error is not smaller" && result.after > 1e-22
      # more digits than the numbers have
      low = CompactQuadratureRule(Float64, refined)
      @test occursin("cannot be written", refused(low).reason)
      # the record does not belong to the rule
      wrong = RuleRecord(; reference="WV15", status="refined", quality="NO", accuracy=1e-60, digits=64)
      @test occursin("not valid", unchanged(p -> replace_rule(p, wrong, refined; replace_published=true), path).reason)

      result = unchanged(p -> replace_rule(p, new_record(refined), refined), path)
      @test !result.ok && occursin("only replaced on request", result.reason) && result.change.points < 1e-32
      result = unchanged(p -> replace_rule(p, new_record(refined), refined; replace_published=true, dry_run=true), path)
      @test result.ok

      result = replace_rule(path, new_record(refined), refined; replace_published=true)
      @test result.ok && result.after < 1e-60 < result.before
      @test isempty(validateRule(path)) && first(readRule(path)).status == "refined"
      @test readdir(dirname(path)) == ["2-5.yml"] && filemode(path) & 0o777 == 0o644
    end
  end
end

@testset "Weights that are not unique" begin
  # Each choice of the two weights gives a rule of degree 1. The published ones are rounded.
  s3, s21 = orbitKind(Triangle(), :s3), orbitKind(Triangle(), :s21)
  rule(w; x=big"0.2") = CompactQuadratureRule(Triangle(), 1, [OrbitBlock(s3, (), 1 - 3w), OrbitBlock(s21, (x,), w)])
  published = change(rule(big"0.2"); weight=(i, w) -> i == 1 ? w + big"3e-10" : w)
  mktempdir() do dir
    path = joinpath(dir, "1-4.yml")
    writeRule(path, RuleRecord(published; reference="TEST", digits=10), published)
    @test published_digits(first(readRule(path))) == 10
    try_rule(new; kwargs...) = replace_rule(path, RuleRecord(new; reference="TEST", status="refined", digits=30), new; replace_published=true, dry_run=true, kwargs...)
    @test try_rule(rule(big"0.2")).ok
    # exact rules with weights that are not the published ones
    for w in (big"0.21", big"0.35", big"-1000.0")
      result = try_rule(rule(w))
      @test !result.ok && result.after < result.before && occursin("change is larger", result.reason)
    end
    @test occursin("sign of a weight", try_rule(rule(big"0.35"); max_change=1).reason)
    @test occursin("moves to the boundary", try_rule(rule(big"0.2"; x=big"0.0"); max_change=1).reason)
    @test occursin("moves to the boundary", try_rule(rule(big"0.2"; x=big"-0.1"); max_change=1).reason)
  end
end

@testset "Refine rule files" begin
  mktempdir() do dir
    path = published_rule(dir, "WV15/triangle/4-6.yml")
    run(path; kwargs...) = refine_rule_file(path; work_type=nothing, kwargs...)
    @test !unchanged(run, path).ok
    @test run(path; replace_published=true).ok
    record = first(readRule(path))
    @test record.status == "refined" && startswith(record.note, "refined from 33 digits, largest change ")
    # nothing to improve
    @test !unchanged(p -> run(p; replace_published=true), path).ok

    # The points and weights are one of many solutions. In the first rule, two points have a distance of 1e-16 to the
    # boundary, but are not on it.
    for file in ("WV15/prism/2-5.yml", "WV15/pyramid/2-5.yml"), bits in (256, 320)
      path = published_rule(dir, file)
      result = run(path; replace_published=true, dry_run=true, bits)
      @test result.ok && result.change.points < 1e-32 && result.change.weights < 1e-32
    end

    # the tolerance cannot be reached
    path = published_rule(dir, "WV15/triangle/5-7.yml")
    result = unchanged(p -> run(p; replace_published=true, tol=0), path)
    @test !result.ok && occursin("does not converge (stagnated)", result.reason)

    # a singular system: two orbits with the same points
    path = joinpath(dir, "singular.yml")
    s21 = orbitKind(Triangle(), :s21)
    twice = CompactQuadratureRule(Triangle(), 2, [OrbitBlock(s21, (big"0.16666666667",), big(1)/6) for _ in 1:2])
    writeRule(path, RuleRecord(twice; reference="TEST", digits=11), twice)
    result = run(path; replace_published=true)
    @test result.ok && result.after < 1e-60 && result.change.points < 1e-10

    # A point on an edge stays there, and cannot be moved away.
    x = 1/sqrt(big(5))
    lobatto(y) = CompactQuadratureRule(Line(), 5, [OrbitBlock(orbitKind(Line(), :symm_r), (y,), big(1)/12), OrbitBlock(orbitKind(Line(), :symm_r), (x,), big(5)/12)])
    path = joinpath(dir, "lobatto.yml")
    writeRule(path, RuleRecord(lobatto(big(1)); reference="TEST", digits=12), lobatto(big(1)))
    @test run(path; replace_published=true, dry_run=true).ok
    moved = lobatto(1 - big"1e-13")
    result = replace_rule(path, RuleRecord(moved; reference="TEST", status="refined", digits=30), moved; replace_published=true, dry_run=true)
    @test occursin("leaves its facet", result.reason)

    # A point beside the boundary, in a rule that is accurate to all digits: y² + 5z² = 2 for the points ±y and ±z
    beside(d) = CompactQuadratureRule(Line(), 3, [OrbitBlock(orbitKind(Line(), :symm_r), (1 + d,), big(1)/12),
      OrbitBlock(orbitKind(Line(), :symm_r), (sqrt((2 - (1 + d)^2)/5),), big(5)/12)])
    for d in (big"1e-14", big"-1e-14")
      path = joinpath(dir, "beside.yml")
      writeRule(path, RuleRecord(beside(d); reference="TEST", status="refined", digits=64), beside(d))
      @test occursin("change is larger", unchanged(p -> run(p; boundary_tol=1e-12, max_change=1e-20), path).reason)
      @test run(path; boundary_tol=1e-12).ok
      record, rule = readRule(BigFloat, path)
      @test first(orbitParameters(rule)) == 1 && record.accuracy < 1e-61
      @test startswith(record.note, "points moved back to the boundary, largest change ")
      # the points are on the boundary now
      run(path; boundary_tol=1e-12)
      @test first(readRule(path)).note == record.note
    end

    # a point on the edge between two vertices, where the distance of the rounded numbers is not exactly 0
    s111, a = orbitKind(Triangle(), :s111), big(1)/3
    edge = CompactQuadratureRule(Triangle(), 1, [OrbitBlock(s111, (a, 1 - a - big"1e-14"), big(1)/6)])
    path = joinpath(dir, "edge.yml")
    writeRule(path, RuleRecord(edge; reference="TEST", status="refined", digits=64), edge)
    @test run(path; boundary_tol=1e-12).ok

    # numbers that are less accurate than their digits
    path = joinpath(dir, "inaccurate.yml")
    s21 = CompactQuadratureRule(Triangle(), 2, [OrbitBlock(orbitKind(Triangle(), :s21), (big(1)/6 + big"1e-12",), big(1)/3)])
    writeRule(path, RuleRecord(s21; reference="TEST", digits=16), s21)
    @test occursin("change is larger", unchanged(p -> run(p; replace_published=true), path).reason)
    @test occursin("change is larger", unchanged(p -> run(p; replace_published=true, error_factor=0.01), path).reason)
    @test run(path; replace_published=true, error_factor=10).ok
  end
end

@testset "Optimize rule files" begin
  mktempdir() do dir
    # Two files with the same name. Both have an error of about 1e-10, and the optimization changes the points.
    paths = map(("AAA", "BBB")) do source
      path = joinpath(dir, "db", source, "triangle", "2-3.yml")
      mkpath(dirname(path))
      x = source == "AAA" ? big"0.1666666666" : big"0.1666666667"
      rule = CompactQuadratureRule(Triangle(), 2, [OrbitBlock(orbitKind(Triangle(), :s21), (x,), big(1)/3)])
      writeRule(path, RuleRecord(rule; reference=source, digits=30), rule)
      path
    end
    out = joinpath(dir, "candidates")
    results = [unchanged(p -> optimize_rule_file(p; candidate_dir=out), path) for path in paths]
    @test all(r -> r.action == :candidate && occursin("change is larger", r.close_reason), results)
    @test [r.output for r in results] == [joinpath(out, s, "triangle", "2-3.yml") for s in ("AAA", "BBB")]
    @test [first(readRule(r.output)).reference for r in results] == ["AAA", "BBB"]
    @test unchanged(p -> optimize_rule_file(p), first(paths)).output === nothing

    # the published digits allow this change
    result = optimize_rule_file(first(paths); max_change=1e-8, replace_published=true)
    @test result.action == :overwrite && first(readRule(first(paths))).status == "refined"
  end
end

# The rules whose weights were replaced by others (F-63), if the external rules are available
if length(rule_roots()) > 1
  @testset "Weights of LL24" for file in ("LL24/triangle/2-12-gl-n5.yml", "LL24/triangle/2-15-gl-n6.yml")
    isfile(joinpath(last(rule_roots()), file)) || continue
    mktempdir() do dir
      path = copy_rule(dir, file; root=last(rule_roots()))
      record, rule = readRule(BigFloat, path)
      new = withWeights(rule, getCompactWeights(withoutWeights(rule)))
      result = unchanged(p -> replace_rule(p, RuleRecord(record, new; status="refined"), new; replace_published=true), path)
      @test !result.ok
    end
  end
end
end
