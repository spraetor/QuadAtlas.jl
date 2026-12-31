# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    getProperties(ref::ReferenceElement, points::AbstractVector, weights::AbstractVector; tol)

Collect properties of a quadrature given as vector of points and weights.
Currently, three properties are checked:
1. positive weights: property `:positive`
2. points strictly inside the domain: property `:inside`
3. points are inside or on the boundary of the domain: property `:boundary`

The points are on the boundary if their distance to it is not larger than `tol`, by default
[`boundaryTolerance`](@ref) of the number type.

The function returns a vector of properties as corresponding Symbols.
"""
function getProperties(ref::ReferenceElement, points::AbstractVector, weights::AbstractVector; tol::Real=boundaryTolerance(eltype(eltype(points))))
  T = eltype(weights)
  properties = Symbol[]
  if all(weights .> zero(T))
    push!(properties, :positive)
  end

  Ω, S = domain(ref), eltype(eltype(points))
  xs = map(_to_canonical(ref, S), points)
  margin = minimum(x -> _margin(Ω, x), xs)
  if margin > tol
    push!(properties, :inside)
  elseif margin >= -tol
    push!(properties, :boundary)
  end

  return properties
end


"""
    getProperties(qr::QuadratureRule; tol)

Collect properties of a quadrature rule.
"""
getProperties(qr::QuadratureRule; kwargs...) = getProperties(qr.ref, qr.points, qr.weights; kwargs...)


"""
    getQuality(properties::AbstractVector{Symbol})
    getQuality(ref::ReferenceElement, points::AbstractVector, weights::AbstractVector; tol)
    getQuality(qr::QuadratureRule; tol)

Return the short quality marker associated with a quadrature rule. It is computed from the points and
weights with the tolerance of [`getProperties`](@ref).

For real-valued rules, the following markers are used:
- `:PI`: all weights are positive and all points are strictly inside the domain
- `:PB`: all weights are positive and all points are inside or on the boundary
- `:PO`: all weights are positive and at least one point is outside the domain
- `:NI`: at least one weight is non-positive and all points are strictly inside
- `:NB`: at least one weight is non-positive and all points are inside or on the boundary
- `:NO`: at least one weight is non-positive and at least one point is outside the domain

The literature also uses `:PC`, `:NC`, and `:CC` for rules with complex-valued
coordinates or weights. These markers are not produced by `QuadratureRule`,
which stores real-valued rules only.
"""
function getQuality(properties::AbstractVector{Symbol})
  prefix = :positive in properties ? "P" : "N"
  suffix = :inside in properties ? "I" : :boundary in properties ? "B" : "O"
  Symbol(prefix * suffix)
end

getQuality(ref::ReferenceElement, points::AbstractVector, weights::AbstractVector; kwargs...) =
  getQuality(getProperties(ref, points, weights; kwargs...))

getQuality(qr::QuadratureRule; kwargs...) = getQuality(getProperties(qr; kwargs...))


# all permutations of 1:n (n ≤ 4 in practice)
function _permutations(n::Integer)
  n == 1 && return [[1]]
  [insert!(copy(p), k, n) for p in _permutations(n - 1) for k in 1:n]
end

"""
    symmetryResidual(qr::QuadratureRule)

The largest deviation of a rule from the full symmetry group of its reference element: on simplices
all permutations of the vertices, on cubes all permutations and reflections of the coordinate axes.
For each symmetry, the images of all points are assigned to the points of the rule, each point once. The
deviation is the largest difference of their orbit coordinates (see [`orbitCoordinates`](@ref)) and of
their weights, relative to the volume, for the assignment with the smallest value. The result is the
largest deviation for all symmetries.

The result is `nothing` for prisms and pyramids.
"""
symmetryResidual(qr::QuadratureRule) = _symmetry_residual(qr, Inf)

"""
    isFullySymmetric(qr::QuadratureRule; tol=1e-10)

Return `true` if the rule is invariant under the full symmetry group of its reference element, i.e. if
its [`symmetryResidual`](@ref) is not larger than `tol`. On simplices, such a rule does not depend on
the numbering of the vertices. Returns `nothing` for prisms and pyramids.
"""
function isFullySymmetric(qr::QuadratureRule; tol::Real=1e-10)
  residual = _symmetry_residual(qr, tol)
  return isnothing(residual) ? nothing : residual <= tol
end

# The symmetry residual. The computation stops as soon as it is larger than `limit`.
function _symmetry_residual(qr::QuadratureRule{Ω}, limit::Real) where {Ω}
  Ω <: Union{AbstractSimplex,AbstractCube} || return nothing
  cqr = canonical(qr)
  vs = [collect(orbitCoordinates(Ω(), p)) for p in cqr.points]
  ws = cqr.weights ./ volume(cqr.ref)
  if Ω <: AbstractSimplex
    actions = [v -> v[π] for π in _permutations(dimension(Ω) + 1)]
  else
    d = dimension(Ω)
    actions = [v -> s .* v[π] for π in _permutations(d)
               for s in Iterators.product(ntuple(_ -> (-1, 1), d)...) .|> collect]
  end
  T = promote_type(eltype(eltype(vs)), eltype(ws))
  difference(v, w, u, wu) = max(maximum(i -> abs(v[i] - u[i]), eachindex(v, u)), abs(w - wu))

  # Find the closest point with Float64. If several points are equally close, compare with all digits.
  vs64, ws64 = [Float64.(v) for v in vs], Float64.(ws)
  ties = 16 * eps(max(1.0, maximum(abs, ws64)))
  distances = zeros(length(vs))
  residual = zero(T)
  for g in actions
    images = [g(v) for v in vs]
    cost(i, j) = difference(images[i], ws[i], vs[j], ws[j])
    function nearest(i)
      gv = g(vs64[i])
      for j in eachindex(vs64)
        distances[j] = difference(gv, ws64[i], vs64[j], ws64[j])
      end
      closest = minimum(distances)
      candidates = findall(<=(closest + ties), distances)
      return length(candidates) == 1 ? only(candidates) : argmin(j -> cost(i, j), candidates)
    end
    residual = max(residual, _matching_distance(cost, length(vs); limit, nearest))
    residual > limit && return residual
  end
  return residual
end
