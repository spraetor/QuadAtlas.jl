# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using QuadAtlas: MomentProblem
using Test
isdefined(@__MODULE__, :positional_rule) || include("positional.jl")
isdefined(@__MODULE__, :conical_rule) || include("conical.jl")
isdefined(@__MODULE__, :NoGradient) || include("nogradient.jl")

const REFINE_DOMAINS = (Line(), Triangle(), Quadrilateral(), Tetrahedron(), Hexahedron(), Prism(), Pyramid())

database_rule(T, file) = last(readRule(T, joinpath(@__DIR__, "..", "rules", "compact", file)))
rounded(rule, digits) = CompactQuadratureRule(rule.domain, rule.degree,
  [OrbitBlock(b.kind, round.(b.params; digits), round(b.weight; digits)) for b in eachorbit(rule)])
error_of(rule) = quadratureAccuracy(expand(rule))

@testset "Moment equations ($(nameof(typeof(Ω))))" for Ω in REFINE_DOMAINS
  # one orbit of each kind, with points inside
  params = (big"0.11", big"0.23", big"0.31")
  kinds = orbitCatalog(Ω)
  rule = CompactQuadratureRule(Ω, 4, [OrbitBlock(k, params[1:nparams(k)], big(i)/10) for (i, k) in enumerate(kinds)])
  problem = MomentProblem(rule)
  x = problem.seed
  @test x == [orbitParameters(rule); orbitWeights(rule)] && eachorbit(QuadAtlas._rule(problem, x)) == eachorbit(rule)
  @test maximum(abs, QuadAtlas._residual(problem, x)) ≈ error_of(rule)
  # the Jacobian and finite differences of the residual
  J, h = QuadAtlas._jacobian(problem, x), big"1e-25"
  for c in eachindex(x)
    e = [i == c ? h : zero(h) for i in eachindex(x)]
    @test J[:, c] ≈ (QuadAtlas._residual(problem, x + e) - QuadAtlas._residual(problem, x - e)) / 2h atol=1e-40
  end
  @test maximum(abs, J - QuadAtlas._jacobian(MomentProblem(rule; basis=NoGradient(problem.basis)), x)) < 1e-45
  # only the weights are unknown
  fixed = MomentProblem(rule; fix_points=true)
  @test fixed.seed == orbitWeights(rule) && QuadAtlas._jacobian(fixed, fixed.seed) == J[:, end-length(kinds)+1:end]
end

@testset "Points on the boundary" begin
  free(Ω, name, params; kwargs...) = (rule = CompactQuadratureRule(Ω, 1, [OrbitBlock(orbitKind(Ω, name), params, 1.0)]);
    QuadAtlas._nfree(MomentProblem(rule; kwargs...)))
  @test free(Triangle(), :s21, (0.2,)) == 1
  @test free(Triangle(), :s21, (0.0,)) == free(Triangle(), :s21, (0.5,)) == 0    # vertices, midpoints
  @test free(Triangle(), :s111, (0.0, 0.3)) == free(Triangle(), :plain, (0.3, 0.7)) == 1
  @test free(Triangle(), :plain, (1e-15, 1.0)) == 0
  @test free(Triangle(), :s21, (1e-15,); boundary_tol=1e-16) == 1
  @test free(Tetrahedron(), :plain, (0.2, 0.3, 0.5)) == 2
  @test free(Tetrahedron(), :s1111, (0.0, 0.0, 0.3)) == 1
  @test free(Hexahedron(), :symm_rst, (0.3, 1.0, 0.2)) == 2
  @test free(Prism(), :s111_pm, (0.2, 0.3, 1.0)) == 2
  @test free(Pyramid(), :d4_ab_z, (0.3, 0.5, 0.0)) == 2     # |x| = (1-z)/2
  @test free(Pyramid(), :d4_a0_z, (0.0, 1.0)) == 0          # apex

  # The Gauss-Lobatto rule with 4 points, given with an end point that is rounded to a point inside
  symm = orbitKind(Line(), :symm_r)
  lobatto = CompactQuadratureRule(Line(), 5, [OrbitBlock(symm, (big"0.9999999999999",), big"0.0833"), OrbitBlock(symm, (big"0.4472",), big"0.4167")])
  r = refine(lobatto)
  @test r.status == :converged && orbitParameters(r.rule)[1] == 1 && r.unknowns == 3
  @test orbitParameters(r.rule)[2] ≈ 1/sqrt(big(5)) && orbitWeights(r.rule) ≈ [big(1)/12, big(5)/12]
end

@testset "Refine" begin
  setprecision(BigFloat, 256) do
    # symmetric 7-point degree-5 rule, positions given to 10 digits only
    cqr = positional_rule(Triangle(), 5, [1,2,0], BigFloat[big"1.012865073e-01", big"4.701420641e-01"])
    @test error_of(cqr) > big"1e-12"
    r = refine(cqr)
    @test r isa RefineResult{Triangle,BigFloat} && hasWeights(r.rule)
    @test r.status == :converged && isConverged(r) && r.rank == r.unknowns == 5
    @test r.initial_residual ≈ error_of(cqr)
    @test r.residual ≈ error_of(r.rule) atol=1e-75
    @test r.residual < big"1e-74" && r.iterations <= 4 && r.evaluations == r.iterations + 1
    @test maximum(abs, orbitParameters(r.rule) - orbitParameters(cqr)) == r.point_change < big"1e-9"
    @test occursin("converged", sprint(show, r))

    # the same rule with finite differences
    slow = refine(cqr; basis=NoGradient(ModalPolySet(BigFloat, Triangle(), 5)))
    @test slow.status == :converged && slow.iterations >= r.iterations
    @test orbitParameters(slow.rule) ≈ orbitParameters(r.rule) atol=1e-73

    # nothing to do, and no step allowed
    again = refine(r.rule)
    @test again.status == :already_accurate && eachorbit(again.rule) == eachorbit(r.rule) && again.iterations == 0 && isnothing(again.rank)
    @test refine(cqr; maxiters=1).status == :maxiters
    start = refine(cqr; maxiters=0)
    @test start.status == :maxiters && orbitParameters(start.rule) == orbitParameters(cqr) && hasWeights(start.rule)

    cqr = positional_rule(Tetrahedron(), 5, [0,2,1,0],
      BigFloat[big"3.108859193e-01", big"9.273525031e-02", big"4.550370413e-02"])
    r = refine(cqr)
    @test isConverged(r) && abs(sum(expand(r.rule).weights) - big(4)/3) < big"1e-70"

    # general points
    cqr = rounded(conical_rule(BigFloat), 10)
    @test error_of(cqr) > big"1e-12"
    r = refine(cqr)
    @test isConverged(r) && r.point_change < big"1e-8"

    # the precision of Float64 is exhausted
    r = refine(database_rule(Float64, "WV15/triangle/12-33.yml"); tol=0)
    @test r.status == :stagnated && !isConverged(r) && r.residual < 1e-14 && r.point_change < 1e-13
  end
end

@testset "Rules that are not isolated" begin
  # There are other rules arbitrarily close. The change must not be larger than the rounding of the numbers.
  for (file, dependent) in ("WV15/pyramid/2-5.yml" => 1, "WV15/pyramid/5-15.yml" => 1, "WV15/prism/3-8.yml" => 1)
    rule = database_rule(BigFloat, file)
    r = refine(rule)
    @test isConverged(r) && r.rank == r.unknowns - dependent
    @test max(r.point_change, r.weight_change) < 1e-32
    r = refine(rounded(rule, 8))
    @test isConverged(r) && max(r.point_change, r.weight_change) < 1e-6
  end
  # more unknowns than equations: a rule of degree 1 with points on the edges
  s111, s21 = orbitKind(Triangle(), :s111), orbitKind(Triangle(), :s21)
  rule = CompactQuadratureRule(Triangle(), 1, [OrbitBlock(s111, (0.0, 0.3), 0.1), OrbitBlock(s21, (0.25,), 0.1334)])
  r = refine(rule)
  @test isConverged(r) && r.unknowns == 4 && r.rank == 1 && r.weight_change < 1e-4
  @test orbitParameters(r.rule)[1] == 0
  # two orbits with the same points, and nearly the same points
  for ε in (big"0.0", big"1e-12")
    rule = CompactQuadratureRule(Triangle(), 2, [OrbitBlock(s21, (big"0.16666667" + i*ε,), big(1)/6) for i in 0:1])
    r = refine(rule)
    @test isConverged(r) && r.point_change < 1e-8 && r.weight_change < 1e-8
  end
end

@testset "Limits of the refinement" begin
  s3, s21 = orbitKind(Triangle(), :s3), orbitKind(Triangle(), :s21)
  # the exact weight 1/3 is too far away
  rule = CompactQuadratureRule(Triangle(), 2, [OrbitBlock(s21, (0.17,), 0.3)])
  r = refine(rule; max_change=1e-3)
  @test r.status in (:infeasible, :maxiters) && r.weight_change <= 1e-3 && r.point_change <= 1e-3 && r.residual <= r.initial_residual
  @test refine(rule).status == :converged
  # The 4-point rule of degree 3 has a negative weight.
  rule = CompactQuadratureRule(Triangle(), 3, [OrbitBlock(s3, (), 0.01), OrbitBlock(s21, (0.2,), 0.33)])
  r = refine(rule; max_change=1)
  @test !isConverged(r) && all(>(0), orbitWeights(r.rule)) && r.residual <= r.initial_residual
  # no rule of degree 5 with these orbits
  rule = CompactQuadratureRule(Triangle(), 5, [OrbitBlock(s21, (0.17,), 1/3)])
  r = refine(rule)
  @test r.status in (:stagnated, :infeasible, :maxiters) && r.residual <= r.initial_residual

  # only the weights
  rule = withoutWeights(database_rule(BigFloat, "WV15/triangle/4-6.yml"))
  r = refine(rule; fix_points=true)
  @test orbitParameters(r.rule) == orbitParameters(rule) && r.unknowns == 2 && r.point_change == 0
  @test orbitWeights(r.rule) ≈ getCompactWeights(rule)
  # the given weights are the start
  r = refine(withWeights(rule, getCompactWeights(rule) .+ big"1e-5"); fix_points=true)
  @test r.initial_residual > 1e-6 && r.residual < 1e-32
end
