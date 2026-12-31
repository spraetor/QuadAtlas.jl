# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    optimize(cqr::CompactQuadratureRule; maxiters=1000, tol=100*eps(T), solver=:tr, show_trace=false, fix_points=false, boundary_tol, basis, solver_kwargs...)

Solve the moment equations with a method of NonlinearSolve.jl, starting with the points and weights of `cqr`, and return
a [`RefineResult`](@ref). This function is only available after `using NonlinearSolve`.

Use this function for rules that are too inaccurate for [`refine`](@ref). The unknowns and the equations are the same, but
the result can be a rule that is not close to `cqr`: the steps are not the smallest possible ones, and there is no limit
for the change. Points on the boundary stay on the same facets. If a point leaves the domain or a weight changes its sign,
the status is `:infeasible`, also if the error is small. The status is computed from the error of the result and does not
depend on the return code of the solver. The `rank` is not computed, and `iterations` is 0 if the solver does not count them.

Allowed values of `solver` are the following, or an algorithm of NonlinearSolve.jl:
- `:tr`: TrustRegion
- `:lm`: Levenberg-Marquardt. This method often stops shortly before the tolerance is reached; use `refine` for the last steps.
- `:gn`: Gauss-Newton
- `:str`: SimpleTrustRegion

`tol`, `fix_points`, `boundary_tol` and `basis` are described in [`refine`](@ref). Additional keyword arguments are forwarded to the
constructor of the selected solver.
"""
function optimize(args...; kwargs...)
  isnothing(Base.get_extension(@__MODULE__, :QuadAtlasNonlinearSolveExt)) &&
    error("`optimize` needs the package NonlinearSolve. Load it with `using NonlinearSolve`. " *
          "To improve a rule that is already accurate to a few digits, use `refine`, which needs no other package.")
  throw(MethodError(optimize, args))
end
