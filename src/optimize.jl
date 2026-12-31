# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

import NonlinearSolve as NLS

"""
    optimize(cqr::CompactQuadratureRule; maxiters=1000, show_trace=false, solver=:lm, basis, solver_kwargs...)

Optimize the points of a compact rule by minimizing the quadrature residual on a set of
polynomial basis functions, given by the keyword `basis`, see [`getWeights`](@ref). The unknowns are the parameters of
the orbits. The weights are computed by a least-squares solve in every evaluation of the
residual. Weights of `cqr` are not used, and the result has no weights: they are computed
when it is expanded.

Allowed solvers:
- `:lm`: Levenberg-Marquardt
- `:tr`: TrustRegion
- `:gn`: Gauss-Newton
- `:str`: SimpleTrustRegion

Additional keyword arguments are forwarded to the selected solver constructor.
"""
function optimize(cqr::CompactQuadratureRule{Ω,T};
                  maxiters=1_000, show_trace=false, solver=:lm, basis=DEFAULT_BASIS, solver_kwargs...) where {Ω,T}
  B = _basis(basis, T, cqr.domain, cqr.degree)
  b = moments(B)
  kinds = map(b -> b.kind, eachorbit(cqr))
  solver = _nonlinear_solver(T, solver; solver_kwargs...)

  residual(p, _) = _residual(p, Ω, kinds, B, b)
  prob = NLS.NonlinearProblem(residual, orbitParameters(cqr))
  sol = NLS.solve(prob, solver; maxiters, show_trace=Val(show_trace))
  return CompactQuadratureRule{Ω,T}(cqr.domain, cqr.degree, _with_parameters(kinds, sol.u, Ω))
end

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
    error("Unrecognized solver argument. Use one of {:lm, :tr, :gn, :str}")
  end
end

_nonlinear_solver(::Type, solver; solver_kwargs...) = solver

# Compute the quadrature residual given by `A_ij * w_j - b_i` with
# - `b_i` the exact integral of the ith basis function pᵢ
# - `w_j` the quadrature weight associated to the jth symmetry orbit
# - `A_ij` the sum ∑ₖ pᵢ(xₖ) for {xₖ} the points in the jth symmetry orbit.
function _residual(p::AbstractVector, Ω, kinds, basis, b)
  A = orbit_moments(basis, _with_parameters(kinds, p, Ω))
  w = A\b
  return A*w - b
end


"""
    refine(cqr::CompactQuadratureRule; maxiters=10, tol=nothing, basis)

Refine an accurate compact rule to the full precision of its number type `T` by a
Gauss–Newton iteration on the moment equations `∑ⱼ wⱼ ∑_{x ∈ orbitⱼ} φᵢ(x) = ∫φᵢ`,
with the orbit positions and the orbit weights as unknowns.

Each orbit depends only on its own (at most three) parameters, so the Jacobian is
assembled orbit by orbit with central differences in the working precision. This is
much cheaper than [`optimize`](@ref), which differentiates through a least-squares
solve for the weights, but it needs a good starting point: each step roughly doubles
the number of correct digits.

Works with any real number type supported by the package, e.g. `BigFloat` or
`MultiFloats.Float64x4`. If `cqr` has no weights, the iteration starts with those computed
by [`getCompactWeights`](@ref). The result has weights. The keyword `basis` is described in
[`getWeights`](@ref).
"""
function refine(cqr::CompactQuadratureRule{Ω,T}; maxiters::Integer=10, tol=nothing, basis=DEFAULT_BASIS) where {Ω,T}
  tol = isnothing(tol) ? 100 * eps(T) : T(tol)
  B = _basis(basis, T, cqr.domain, cqr.degree)
  b = moments(B)

  kinds = map(block -> block.kind, eachorbit(cqr))
  p = orbitParameters(cqr)
  w = hasWeights(cqr) ? T[decodeWeight(COMPACT_WEIGHTS, cqr.domain, wⱼ) for wⱼ in orbitWeights(cqr)] :
    getOrbitWeights(cqr; basis=B)

  np = length(p)
  h = cbrt(eps(T))
  for _ in 1:maxiters
    A = orbit_moments(B, _with_parameters(kinds, p, Ω))
    F = A * w - b
    maximum(abs, F) <= tol && break

    # derivatives by the parameters of each orbit, then by the weights
    J = zeros(T, length(b), np + length(w))
    c = 0
    for (j, kind) in enumerate(kinds)
      first_param = c + 1
      for _ in 1:nparams(kind)
        c += 1
        pp = copy(p)
        pp[c] += h
        fp = orbit_moments(B, _with_params(kind, pp, first_param))
        pp[c] -= 2h
        fm = orbit_moments(B, _with_params(kind, pp, first_param))
        J[:, c] = w[j] .* (fp .- fm) ./ (2h)
      end
      J[:, np + j] = A[:, j]
    end
    δ = J \ F
    p .-= δ[1:np]
    w .-= δ[np+1:end]
  end
  refined = CompactQuadratureRule{Ω,T}(cqr.domain, cqr.degree, _with_parameters(kinds, p, Ω))
  return withWeights(refined, [encodeWeight(COMPACT_WEIGHTS, cqr.domain, wⱼ) for wⱼ in w])
end
