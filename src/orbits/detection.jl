# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    detectSymmetryOrbits(domain::AbstractDomain, points::AbstractVector;
                         weights=nothing,
                         kinds=orbitCatalog(domain),
                         point_tol=1e4*eps(T),
                         weight_tol=point_tol)

Find the symmetry orbits formed by `points`. The points must be given in the coordinates
used by the orbits of `domain`, see [`orbitCoordinates`](@ref). `T` is their number type.

Each point is assigned to the first orbit in the order of `kinds` for which all other points
of the orbit are given as well. In the [`orbitCatalog`](@ref), this order starts with the
points of highest symmetry and ends with single points without symmetry (`plain`). An
`ArgumentError` is thrown if a point does not belong to an orbit of the given `kinds`.

Two points are considered equal if they differ by at most `point_tol` in every coordinate.
If `weights` are given, the points of an orbit must also have equal weights, up to
`weight_tol` times the largest absolute value of all weights. Give larger tolerances if the
points and weights are known with fewer digits than their number type has. With a tolerance
that is too large, a rule that is only nearly symmetric is changed to a symmetric one, which
can be much less accurate. Compare the [`quadratureAccuracy`](@ref) of both rules to check
this.

The result is a vector of [`OrbitBlock`](@ref)s, sorted by the order of the orbits in the
catalog. If `weights` are given, the weight of an orbit is that of one of its points. Use
[`compact(::QuadratureRule)`](@ref) to find the orbits of a quadrature rule.
"""
function detectSymmetryOrbits(domain::AbstractDomain, points::AbstractVector;
                              weights=nothing,
                              kinds=orbitCatalog(domain),
                              point_tol::Union{Real,Nothing}=nothing,
                              weight_tol::Union{Real,Nothing}=point_tol)
  S = mapreduce(eltype, promote_type, points; init=Union{})
  T = S === Union{} ? Float64 : float(S)   # `float(Union{})` is an error before Julia 1.12
  point_tol = isnothing(point_tol) ? _default_atol(T) : point_tol
  weight_tol = isnothing(weight_tol) ? point_tol : weight_tol

  P = orbitCoordinateType(T, domain)
  ps = P[P(p) for p in points]
  ws = isnothing(weights) ? zeros(T, length(ps)) : T[_transform(T, w) for w in weights]
  length(ws) == length(ps) ||
    throw(DimensionMismatch("There are $(length(ps)) points, but $(length(ws)) weights."))
  max_weight_diff = weight_tol * maximum(abs, ws; init=zero(T))

  # points sorted by their first coordinate, to find a point without comparing with all others
  sorted = sort(eachindex(ps); by=i -> ps[i][1])
  used = falses(length(ps))
  orbits = OrbitBlocks{typeof(domain),T}()

  for i in eachindex(ps)
    used[i] && continue
    found = false
    for kind in kinds
      params = compact(kind, ps[i]; atol=point_tol)
      isnothing(params) && continue
      members = _find_orbit(expand(T, kind, params), ps, ws, sorted, used, ws[i], point_tol, max_weight_diff)
      isnothing(members) && continue

      used[members] .= true
      push!(orbits, OrbitBlock(T, kind, params, isnothing(weights) ? nothing : ws[i]))
      found = true
      break
    end
    found || throw(ArgumentError("The point $(ps[i]) does not belong to an orbit of the given kinds."))
  end

  catalog = orbitCatalog(domain)
  return sort!(orbits; by=b -> findfirst(==(b.kind), catalog))
end

# Indices of the unused points `ps` closest to the points `targets` of an orbit, or `nothing`
# if there is no such point for one of them.
function _find_orbit(targets, ps, ws, sorted, used, w, point_tol, max_weight_diff)
  members = Int[]
  for q in targets
    first_index = searchsortedfirst(sorted, q[1] - point_tol; lt=(i, x) -> ps[i][1] < x)
    best, best_dist = 0, point_tol
    for k in first_index:length(sorted)
      i = sorted[k]
      ps[i][1] <= q[1] + point_tol || break
      (used[i] || i in members || abs(ws[i] - w) > max_weight_diff) && continue
      dist = maximum(abs, ps[i] - q)
      if dist <= best_dist
        best, best_dist = i, dist
      end
    end
    best == 0 && return nothing
    push!(members, best)
  end
  return members
end
