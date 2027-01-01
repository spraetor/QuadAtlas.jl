# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Test
isdefined(@__MODULE__, :positional_rule) || include("positional.jl")

# The package can be loaded and used without NonlinearSolve, see also test/refine.jl.
if isnothing(Base.get_extension(QuadAtlas, :QuadAtlasNonlinearSolveExt))
  @test_throws "using NonlinearSolve" optimize(positional_rule(Triangle(), 1, [0,1,0], [0.0]))
end
import NonlinearSolve

@testset "Optimize" begin
  tri = Triangle()
  start = positional_rule(tri, 5, [1,2,0], [4.70e-01, 1.01e-01])
  exact = refine(positional_rule(tri, 5, [1,2,0], [4.7014206410e-01, 1.0128650732e-01])).rule
  @testset "Solver $solver" for solver in (:tr, :gn, :str, NonlinearSolve.TrustRegion())
    r = optimize(start; solver)
    @test r isa RefineResult && r.status == :converged && isnothing(r.rank)
    @test testQuadratureRule(expand(r.rule); tol=1e-13)
    @test orbitParameters(r.rule) ≈ orbitParameters(exact) atol=1e-12
    @test getProperties(expand(r.rule)) == getProperties(expand(exact))
  end
  # the error is reported if the solver stops too early
  r = optimize(start; solver=:lm)
  @test r.residual ≈ quadratureAccuracy(expand(r.rule)) atol=1e-14
  @test isConverged(r) == (r.residual <= 100*eps()) && r.residual < 1e-8
  @test isConverged(refine(r.rule))
  @test optimize(start; maxiters=1).status == :maxiters

  # options of the solver
  @test isConverged(optimize(start; solver=:str, nlsolve_update_rule=Val(true)))
  @test optimize(start; solver=:lm, disable_geodesic=Val(true)).residual < 1e-6
  @test_throws ArgumentError optimize(start; solver=:other)
  @test_throws ArgumentError optimize(start; solver=NonlinearSolve.TrustRegion(), max_trust_radius=1.0)
  @test_throws MethodError optimize(1)

  # an exact rule is not changed
  for (degree, orbits, params) in ((1, [0,1,0], [0.0]), (2, [1,2,0], [0.5, 0.0]))
    r = optimize(positional_rule(tri, degree, orbits, params))
    @test r.status == :already_accurate && orbitParameters(r.rule) == params
  end

  # The weights are part of the start: each choice of them gives a rule of degree 1.
  s3, s21 = orbitKind(tri, :s3), orbitKind(tri, :s21)
  for w in (0.1, 0.2)
    rule = CompactQuadratureRule(tri, 1, [OrbitBlock(s3, (), 1 - 3w + 1e-6), OrbitBlock(s21, (0.2,), w)])
    r = optimize(rule)
    @test isConverged(r)
    @test orbitWeights(r.rule)[2] ≈ w atol=1e-5
  end

  setprecision(BigFloat, 256) do
    r = optimize(CompactQuadratureRule(BigFloat, start))
    @test isConverged(r) && r.residual < 1e-74
  end
end
