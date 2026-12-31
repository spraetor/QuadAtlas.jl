# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using LinearAlgebra: ColumnNorm, LowerTriangular, UpperTriangular, norm, qr
using Printf: @sprintf

"""
    RefineResult

The result of [`refine`](@ref) and [`optimize`](@ref). The fields are

- `rule`: the best rule that was found, with weights. This is the rule at the start if there was no progress.
- `status`: why the iteration stopped
  - `:already_accurate`: the error of the given rule is not larger than the tolerance
  - `:converged`: the error is not larger than the tolerance
  - `:stagnated`: no step makes the error smaller. The precision of the number type is exhausted, or there
    is no exact rule close to the given one
  - `:rank_deficient`: as before, and the equations are linearly dependent
  - `:infeasible`: all steps move a point out of the domain, change the sign of a weight, or are too large
  - `:maxiters`: the largest number of iterations is reached
- `initial_residual`, `residual`: the error of the moment equations before and after, in the measure of
  [`quadratureAccuracy`](@ref)
- `iterations`, `evaluations`: the number of steps, and of evaluations of the residual
- `rank`, `unknowns`: the rank of the equations in the last step (`nothing` if it was not computed), and the
  number of unknowns. If the rank is smaller, there are other rules arbitrarily close to this one.
- `point_change`, `weight_change`: the largest change of the parameters and of the weights of the orbits, relative
  to numbers larger than 1

Use [`isConverged`](@ref) to check whether the error is small enough.
"""
struct RefineResult{Ω<:AbstractDomain,T<:Real}
  rule::CompactQuadratureRule{Ω,T}
  status::Symbol
  initial_residual::T
  residual::T
  iterations::Int
  evaluations::Int
  rank::Union{Nothing,Int}
  unknowns::Int
  point_change::T
  weight_change::T
end

"""
    isConverged(result::RefineResult)

Whether the error of the rule is not larger than the tolerance.
"""
isConverged(result::RefineResult) = result.status in (:converged, :already_accurate)

function Base.show(io::IO, r::RefineResult)
  number(x) = @sprintf("%.1e", x)
  print(io, "RefineResult(:", r.status, ", residual ", number(r.initial_residual), " -> ", number(r.residual), ", ",
    r.iterations, " iterations, rank ", something(r.rank, "?"), " of ", r.unknowns, ", change of points ",
    number(r.point_change), ", weights ", number(r.weight_change), ")")
end

function _refine_result(problem::MomentProblem, x, status; kwargs...)
  points, weights = 1:_nfree(problem), _nfree(problem)+1:length(x)
  return _refine_result(problem, x, status, _largest_change(problem.seed[points], x[points]),
    _largest_change(problem.seed[weights], x[weights]); kwargs...)
end

_refine_result(problem, x, status, point_change, weight_change; initial_residual, residual, iterations, evaluations, rank=nothing) =
  RefineResult(_rule(problem, x), status, initial_residual, residual, iterations, evaluations, rank, length(x), point_change, weight_change)

"""
    refine(cqr::CompactQuadratureRule; maxiters=10, tol=100*eps(T), max_change=0.1, fix_points=false, boundary_tol, basis)

Refine an accurate compact rule to the full precision of its number type `T`, and return a [`RefineResult`](@ref).
This is a Gauss–Newton iteration on the moment equations `∑ⱼ wⱼ ∑_{x ∈ orbitⱼ} φᵢ(x) = ∫φᵢ`,
with the parameters and the weights of the orbits as unknowns. It needs a good starting point:
each step roughly doubles the number of correct digits. See [`optimize`](@ref) for rules that are less accurate.

The result is a rule close to `cqr`:
- Each step is the smallest one that solves the linear equations. Many rules are not isolated, i.e., there are other rules
  with the same orbits arbitrarily close.
- A step is shortened until the error becomes smaller.
- Points stay inside the domain, and points on the boundary stay on the same facets. These are the points
  with a distance of at most `boundary_tol`, by default [`boundaryTolerance`](@ref)`(T)`. Use a smaller value for rules that
  are known with more digits. The weights keep their sign.
- No parameter and no weight changes by more than `max_change`, relative to numbers larger than 1.

The iteration stops if the error, see [`quadratureAccuracy`](@ref), is at most `tol`. With `fix_points=true`, only the
weights change. If `cqr` has no weights, the iteration starts with those that belong to its points.

Works with any floating-point type supported by the package, e.g. `BigFloat` or
`MultiFloats.Float64x4`. The keyword `basis` is described in [`getWeights`](@ref).

# Example
```jldoctest
julia> rule = CompactQuadratureRule(Triangle(), 2, [OrbitBlock(orbitKind(Triangle(), :s21), (0.1667,), 0.3333)]);

julia> result = refine(rule);

julia> result.status
:converged

julia> orbitParameters(result.rule) ≈ [1/6]
true
```
"""
function refine(cqr::CompactQuadratureRule{Ω,T}; maxiters::Integer=10, tol::Union{Nothing,Real}=nothing, max_change::Real=0.1,
                fix_points::Bool=false, boundary_tol::Real=boundaryTolerance(T), basis=DEFAULT_BASIS) where {Ω,T<:AbstractFloat}
  tol = isnothing(tol) ? 100 * eps(T) : T(tol)
  problem = MomentProblem(cqr; basis, fix_points, boundary_tol)
  x = copy(problem.seed)
  A = _orbit_matrix(problem, x)
  F = _residual(problem, x, A)
  initial_residual = residual = maximum(abs, F)
  evaluations, iterations, rank = 1, 0, nothing
  result(status) = _refine_result(problem, x, status; initial_residual, residual, iterations, evaluations, rank)
  residual <= tol && return result(:already_accurate)

  rounding_level = _rounding_level(problem)
  while iterations < maxiters
    trial, feasible = nothing, false
    J = _jacobian(problem, x, A)
    factorization = qr(J, ColumnNorm())
    # The distance to the solution perturbs the Jacobian. Singular values that are not larger than this perturbation can
    # be zero for the solution. If this assumption gives no good step, use the rank for the rounding errors only.
    smallest = _rank_tolerance(J)
    ranks = unique(_rank(factorization, ε) for ε in (clamp(1000 * residual, smallest, max(smallest, T(1e-4))), smallest))
    for r in ranks
      step = _minimum_norm_solution(factorization, F, r)
      next, nevals, isfeasible = _line_search(problem, x, step, F, tol, max_change)
      evaluations += nevals
      feasible |= isfeasible
      if !isnothing(next) && (isnothing(trial) || next.residual < trial.residual)
        trial, rank = next, r
      end
      isnothing(rank) && (rank = r)
      !isnothing(trial) && (trial.residual <= tol || trial.residual < residual/10) && break
    end

    if isnothing(trial)
      feasible || return result(:infeasible)
      return result(rank < length(x) && residual > rounding_level ? :rank_deficient : :stagnated)
    end
    previous = residual
    (; x, A, F, residual) = trial
    iterations += 1
    residual <= tol && return result(:converged)
    # The changes of the residual are only rounding errors.
    residual <= rounding_level && residual > previous/2 && return result(:stagnated)
  end
  return result(:maxiters)
end

# Try the full step, then shorter ones. Returns the first point with a smaller residual, or `nothing`, the number of
# evaluations, and whether there was a feasible point.
function _line_search(problem::MomentProblem{Ω,T}, x, step, F, tol, max_change) where {Ω,T}
  evaluations, feasible = 0, false
  for k in 0:10
    α = T(2)^(-k)
    y = x - α * step
    _isfeasible(problem, y) && _largest_change(problem.seed, y) <= max_change || continue
    feasible = true
    A = _orbit_matrix(problem, y)
    G = _residual(problem, y, A)
    evaluations += 1
    residual = maximum(abs, G)
    if residual <= tol || norm(G) <= (1 - α/1000) * norm(F)
      return (; x=y, A, F=G, residual), evaluations, feasible
    end
  end
  return nothing, evaluations, feasible
end

# Linear dependencies up to rounding errors
_rank_tolerance(A::AbstractMatrix{T}) where {T} = maximum(size(A)) * eps(T)

# The rank from a QR factorization with column pivoting. The diagonal entries of R are sorted by their size.
function _rank(factorization, rtol)
  R = factorization.R
  return count(i -> abs(R[i,i]) > rtol * abs(R[1,1]), 1:minimum(size(R)))
end

# The least-squares solution with the smallest norm, if only the first `rank` rows of R are used
function _minimum_norm_solution(factorization, b::AbstractVector{T}, rank::Integer) where {T}
  n = size(factorization, 2)
  c = (factorization.Q' * b)[1:rank]
  R = factorization.R[1:rank, :]
  if rank == 0
    y = zeros(T, n)
  elseif rank == n
    y = UpperTriangular(R) \ c
  else
    # R = L*Q' with L = [L₁ 0]
    lq = qr(Matrix(transpose(R)))
    y = lq.Q * [LowerTriangular(Matrix(transpose(lq.R))) \ c; zeros(T, n - rank)]
  end
  x = similar(y)
  x[factorization.p] = y
  return x
end
