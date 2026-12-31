# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using LinearAlgebra: ColumnNorm, qr

# The unknowns of the moment equations of a compact rule are the free parameters of its orbits and one
# weight for each orbit. They are used in this order in one vector.

# The points of one orbit as functions of its free parameters `q`. The parameters of the kind are
# `p = offset + matrix * q`. The points of an orbit are affine functions of the parameters on all domains.
struct OrbitChart{T<:Real}
  kind::OrbitKind
  offset::Vector{T}
  matrix::Matrix{T}
  slopes::Vector{Matrix{T}}               # the derivatives of the Cartesian coordinates of each point by `q`
  distance::Vector{T}                     # `distance + distance_slopes * q` are the distances to those facets
  distance_slopes::Matrix{T}              #   that the points must not reach
  moments::Union{Nothing,Vector{T}}       # the orbit moments, if there are no free parameters
end

# The coefficients of the affine function `f` of `N` parameters: f(p) = c + M*p, as exact numbers.
function _affine_coefficients(f, N::Integer)
  unit(i) = Rational{Int}[i == k for k in 1:N]
  c = collect(Rational{Int}, f(unit(0)))
  M = zeros(Rational{Int}, length(c), N)
  for i in 1:N
    M[:, i] = f(unit(i)) - c
  end
  return c, M
end

# The solutions of `G*p + g = 0` as `p = offset + matrix * p[free]`
function _affine_solutions(G::AbstractMatrix{R}, g::AbstractVector{R}) where {R<:Rational}
  N = size(G, 2)
  M = [G -g]
  pivots = Int[]
  for column in 1:N
    row = length(pivots) + 1
    k = findfirst(i -> !iszero(M[i, column]), row:size(M, 1))
    isnothing(k) && continue
    k += row - 1
    M[[row, k], :] = M[[k, row], :]
    M[row, :] ./= M[row, column]
    for i in axes(M, 1)
      i == row || (M[i, :] .-= M[i, column] .* M[row, :])
    end
    push!(pivots, column)
  end
  free = setdiff(1:N, pivots)
  offset, matrix = zeros(R, N), zeros(R, N, length(free))
  for (row, column) in enumerate(pivots)
    offset[column] = M[row, end]
    matrix[column, :] = -M[row, free]
  end
  for (k, column) in enumerate(free)
    matrix[column, k] = 1
  end
  return offset, matrix, free
end

# The chart of an orbit and the values of its free parameters. A point on the boundary stays on the same facets, and
# a point inside stays inside. Points outside are not restricted.
function _orbit_chart(basis, block::OrbitBlock{<:OrbitKind{Ω},T}, fix_points::Bool, tol::Real) where {Ω,T}
  kind, N, d = block.kind, nparams(block), dimension(Ω)
  p = collect(T, block.params)
  points(params) = map(ξ -> cartesianCoordinates(Ω(), ξ), expand(Rational{Int}, kind, params))

  # By symmetry, it is sufficient to look at the first point.
  g, G = _affine_coefficients(params -> _facet_distances(Ω(), first(points(params))), N)
  distances = T.(g) + T.(G) * p
  if fix_points
    offset, matrix, free = p, zeros(T, N, 0), Int[]
  else
    active = findall(δ -> abs(δ) <= tol, distances)
    offset, matrix, free = _affine_solutions(G[active, :], g[active])
  end
  inside = findall(δ -> δ > tol, distances)

  slopes = [T.(last(_affine_coefficients(params -> points(params)[k], N)) * matrix) for k in 1:multiplicity(kind)]
  chart(moments) = OrbitChart{T}(kind, offset, matrix, slopes,
    T.(g[inside]) + T.(G[inside, :]) * T.(offset), T.(G[inside, :] * matrix), moments)
  isempty(free) || return chart(nothing), p[free]
  return chart(orbit_moments(basis, OrbitBlock(T, kind, offset))), p[free]
end

"""
    MomentProblem(cqr::CompactQuadratureRule; basis, fix_points=false, boundary_tol=boundaryTolerance(T))

The moment equations of a compact rule, prepared for a solver. The unknowns `x` are the free parameters of
all orbits, followed by the weights of the orbits in the scaling of the compact rule, see
[`UnitMeasureWeights`](@ref). The residual is `F(x) = (∑ⱼ wⱼ ∑_{y ∈ orbitⱼ} φᵢ(y) - ∫φᵢ)/√V` with the
functions `φᵢ` of the `basis` and the volume `V` of the reference element, so its largest component is
the [`quadratureAccuracy`](@ref).

An orbit with points on the boundary of the domain, up to the distance `boundary_tol`, has only those free
parameters that move the points within the same facets. With `fix_points=true`, only the weights are unknown.

The field `seed` contains the unknowns of the rule `cqr`. If this has no weights, they are computed once from its
points. Use `_residual`, `_jacobian` and `_rule` to evaluate the problem.
"""
struct MomentProblem{Ω<:AbstractDomain,T<:Real,B<:AbstractPolySet}
  domain::Ω
  degree::Int
  basis::B
  moments::Vector{T}
  charts::Vector{OrbitChart{T}}
  scale::T              # √V
  boundary_tol::T
  seed::Vector{T}
end

function MomentProblem(cqr::CompactQuadratureRule{Ω,T}; basis=DEFAULT_BASIS, fix_points::Bool=false,
                       boundary_tol::Real=boundaryTolerance(T)) where {Ω,T}
  B = _basis(basis, T, cqr.domain, cqr.degree)
  charts, q = OrbitChart{T}[], T[]
  for block in eachorbit(cqr)
    chart, params = _orbit_chart(B, block, fix_points, boundary_tol)
    push!(charts, chart)
    append!(q, params)
  end
  b = Vector{T}(moments(B))
  scale = sqrt(T(volume(ReferenceElement(cqr.domain))))
  problem = MomentProblem{Ω,T,typeof(B)}(cqr.domain, cqr.degree, B, b, charts, scale, T(boundary_tol), q)
  append!(q, hasWeights(cqr) ? orbitWeights(cqr) : _initial_weights(problem, q))
  return problem
end

# The weights with the smallest norm among those that solve the equations at the given points. The points are usually
# rounded, so nearly dependent equations are dependent.
function _initial_weights(problem::MomentProblem{Ω,T}, q) where {Ω,T}
  A = map(a -> decodeWeight(COMPACT_WEIGHTS, problem.domain, a), _orbit_matrix(problem, q))
  factorization = qr(A, ColumnNorm())
  return _minimum_norm_solution(factorization, problem.moments, _rank(factorization, max(_rank_tolerance(A), T(1e-8))))
end

_nweights(problem::MomentProblem) = length(problem.charts)
_nfree(problem::MomentProblem) = length(problem.seed) - _nweights(problem)
_nfree(chart::OrbitChart) = size(chart.matrix, 2)

# Call `f(j, chart, q)` for all orbits, with the free parameters `q` of the orbit.
function _each_chart(f, problem::MomentProblem, x::AbstractVector)
  first_param = 1
  for (j, chart) in enumerate(problem.charts)
    range = first_param:first_param+_nfree(chart)-1
    f(j, chart, x[range], range)
    first_param = last(range) + 1
  end
end

_orbit(chart::OrbitChart{T}, q, weight=nothing) where {T} = OrbitBlock(T, chart.kind, chart.offset + chart.matrix * q, weight)

# The orbit moments, one column for each orbit
function _orbit_matrix(problem::MomentProblem{Ω,T}, x::AbstractVector) where {Ω,T}
  A = Matrix{T}(undef, length(problem.moments), _nweights(problem))
  _each_chart(problem, x) do j, chart, q, _
    A[:, j] = isnothing(chart.moments) ? orbit_moments(problem.basis, _orbit(chart, q)) : chart.moments
  end
  return A
end

_decoded_weights(problem::MomentProblem, x) =
  map(w -> decodeWeight(COMPACT_WEIGHTS, problem.domain, w), x[_nfree(problem)+1:end])

# The residual for the unknowns `x`. The matrix `A` is needed again for the Jacobian.
_residual(problem::MomentProblem, x::AbstractVector, A=_orbit_matrix(problem, x)) =
  (A * _decoded_weights(problem, x) - problem.moments) ./ problem.scale

# The derivatives of the residual: ∂F/∂qⱼ = wⱼ ∑ₖ ∇φ(yₖ) ∂yₖ/∂qⱼ for the points yₖ of the orbit j, and the orbit moments for ∂F/∂wⱼ
function _jacobian(problem::MomentProblem{Ω,T}, x::AbstractVector, A=_orbit_matrix(problem, x)) where {Ω,T}
  J = zeros(T, length(problem.moments), length(x))
  gradients = Matrix{T}(undef, length(problem.moments), dimension(Ω))
  weights = _decoded_weights(problem, x)
  _each_chart(problem, x) do j, chart, q, range
    isempty(range) || _add_derivatives!(view(J, :, range), gradients, problem.basis, _orbit(chart, q), chart.slopes, weights[j])
  end
  for j in 1:_nweights(problem)
    J[:, _nfree(problem)+j] = map(a -> decodeWeight(COMPACT_WEIGHTS, problem.domain, a), view(A, :, j))
  end
  J ./= problem.scale
  return J
end

# A separate function, so that it is compiled for the kind of the orbit.
function _add_derivatives!(J, gradients, basis, block::OrbitBlock{<:OrbitKind{Ω}}, slopes, weight) where {Ω}
  for (ξ, slope) in zip(expand(block), slopes)
    gradient!(gradients, basis, cartesianCoordinates(Ω(), ξ))
    for c in axes(slope, 2), l in axes(slope, 1)
      iszero(slope[l, c]) || (@views J[:, c] .+= (weight * slope[l, c]) .* gradients[:, l])
    end
  end
end

# The rule for the unknowns `x`
function _rule(problem::MomentProblem{Ω,T}, x::AbstractVector) where {Ω,T}
  orbits = OrbitBlocks{Ω,T}()
  _each_chart(problem, x) do j, chart, q, _
    push!(orbits, _orbit(chart, q, x[_nfree(problem)+j]))
  end
  return CompactQuadratureRule{Ω,T}(problem.domain, problem.degree, orbits)
end

# Whether all points that are inside for the seed are inside for `x`, and all weights have the same sign.
function _isfeasible(problem::MomentProblem{Ω,T}, x::AbstractVector) where {Ω,T}
  all(isfinite, x) || return false
  weights = _nfree(problem)+1:length(x)
  all(i -> iszero(problem.seed[i]) || sign(x[i]) == sign(problem.seed[i]), weights) || return false
  feasible = true
  _each_chart(problem, x) do _, chart, q, _
    feasible &= all(δ -> δ > problem.boundary_tol, chart.distance + chart.distance_slopes * q)
  end
  return feasible
end

# The largest change of the numbers `x`, relative to numbers larger than 1
_largest_change(old, new) = maximum(((x, y),) -> abs(x - y) / max(1, abs(x)), zip(old, new); init=zero(eltype(new)))

# The size of the rounding errors in the residual of the seed: the sum of the absolute values of all terms, times a
# few eps(T).
function _rounding_level(problem::MomentProblem{Ω,T}) where {Ω,T}
  rule = expand(_rule(problem, problem.seed))
  terms = abs.(evaluate(problem.basis, rule.points)) * abs.(rule.weights)
  return 10 * eps(T) * maximum(terms) / problem.scale
end
