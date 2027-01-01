# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

module QuadAtlasNonlinearSolveExt

using QuadAtlas
import NonlinearSolve as NLS
using QuadAtlas: DEFAULT_BASIS, MomentProblem, _isfeasible, _jacobian, _refine_result, _residual

function QuadAtlas.optimize(cqr::CompactQuadratureRule{Ω,T}; maxiters::Integer=1_000, tol::Union{Nothing,Real}=nothing,
                            solver=:tr, show_trace::Bool=false, fix_points::Bool=false,
                            boundary_tol::Real=boundaryTolerance(T), basis=DEFAULT_BASIS, solver_kwargs...) where {Ω,T<:AbstractFloat}
  tol = isnothing(tol) ? 100 * eps(T) : T(tol)
  algorithm = _nonlinear_solver(T, solver; solver_kwargs...)
  problem = MomentProblem(cqr; basis, fix_points, boundary_tol)
  x = problem.seed
  initial_residual = maximum(abs, _residual(problem, x))
  initial_residual <= tol && return _refine_result(problem, x, :already_accurate;
    initial_residual, residual=initial_residual, iterations=0, evaluations=1)

  f = NLS.NonlinearFunction{false}((x, _) -> _residual(problem, x); jac=(x, _) -> _jacobian(problem, x))
  sol = NLS.solve(NLS.NonlinearLeastSquaresProblem{false}(f, copy(x)), algorithm;
    abstol=tol, reltol=tol, maxiters, show_trace=Val(show_trace))

  # The error is computed again: the solver can stop with success at a local minimum of the residual.
  residual = all(isfinite, sol.u) ? maximum(abs, _residual(problem, sol.u)) : T(Inf)
  better = residual < initial_residual
  status = better && !_isfeasible(problem, sol.u) ? :infeasible :
    residual <= tol ? :converged :
    sol.retcode == NLS.ReturnCode.MaxIters ? :maxiters : :stagnated
  return _refine_result(problem, better ? sol.u : x, status; initial_residual, residual=better ? residual : initial_residual,
    iterations=something(_count(sol, :nsteps), 0), evaluations=something(_count(sol, :nf), 0) + 2)
end

# SimpleTrustRegion has no statistics.
_count(sol, name) = isnothing(sol.stats) ? nothing : getproperty(sol.stats, name)

function _nonlinear_solver(::Type{T}, solver::Symbol; solver_kwargs...) where {T}
  if solver == :lm
    # Work around a LinearSolve QR cache type mismatch for non-BLAS element types
    # (e.g. Float128, Double64) by using Julia's native `\` linsolve path.
    defaults = T <: Union{Float32, Float64} ? (;) : (; linsolve = (\))
    return NLS.LevenbergMarquardt(; defaults..., solver_kwargs...)
  elseif solver == :tr
    return NLS.TrustRegion(; solver_kwargs...)
  elseif solver == :gn
    return NLS.GaussNewton(; solver_kwargs...)
  elseif solver == :str
    return NLS.SimpleTrustRegion(; solver_kwargs...)
  else
    throw(ArgumentError("Unknown solver :$solver. Use one of :lm, :tr, :gn, :str, or an algorithm of NonlinearSolve."))
  end
end

function _nonlinear_solver(::Type, solver; solver_kwargs...)
  isempty(solver_kwargs) || throw(ArgumentError("Unknown keyword arguments: $(join(keys(solver_kwargs), ", ")). Pass the options of the solver to its constructor."))
  return solver
end

end
