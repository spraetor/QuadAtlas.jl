# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    _matching_distance(cost, n; limit=Inf, nearest=...)

The smallest value of `maximum(cost(i, π(i)) for i in 1:n)` for all permutations `π` of `1:n`. If this is
larger than `limit`, the result is only a lower bound that is also larger than `limit`.

`nearest(i)` returns the index `j` with the smallest `cost(i, j)`.
"""
function _matching_distance(cost, n::Integer; limit::Real=Inf, nearest=i -> argmin(j -> cost(i, j), 1:n))
  # each index `i` has at least the distance to the closest `j`
  js = zeros(Int, n)
  bound = zero(cost(1, 1))
  for i in 1:n
    js[i] = nearest(i)
    bound = max(bound, cost(i, js[i]))
    bound > limit && return bound
  end
  allunique(js) && return bound

  # Some `j` is the closest one of several `i`. Use it once and add the others one by one on the path
  # through the pairs whose largest cost is minimal.
  costs = [cost(i, j) for i in 1:n, j in 1:n]
  unreachable = 2 * maximum(costs) + 1
  owner = zeros(Int, n)   # the index `i` that is assigned to `j`
  free = Int[]
  for i in 1:n
    owner[js[i]] == 0 ? (owner[js[i]] = i) : push!(free, i)
  end
  for start in free
    path_cost = fill(unreachable, n)
    previous = zeros(Int, n)   # the index `j` before this one on the path, or 0
    done = falses(n)
    i, last_j, current = start, 0, bound
    while true
      for j in 1:n
        c = max(current, costs[i, j])
        if !done[j] && c < path_cost[j]
          path_cost[j], previous[j] = c, last_j
        end
      end
      last_j = argmin(j -> done[j] ? unreachable : path_cost[j], 1:n)
      done[last_j] = true
      current = path_cost[last_j]
      current > limit && return current
      owner[last_j] == 0 && break
      i = owner[last_j]
    end
    bound = current
    while last_j != 0
      j = previous[last_j]
      owner[last_j] = j == 0 ? start : owner[j]
      last_j = j
    end
  end
  return bound
end

"""
    _rule_distance(qr1::QuadratureRule, qr2::QuadratureRule)

The largest difference of the coordinates and weights of two rules on the same reference element, for the
order of the points with the smallest value. It is `Inf` if the numbers of points are different.
"""
function _rule_distance(qr1::QuadratureRule, qr2::QuadratureRule)
  length(qr1) == length(qr2) || return Inf
  cost(i, j) = mapreduce(abs, max, qr1.points[i] - qr2.points[j]; init=abs(qr1.weights[i] - qr2.weights[j]))
  return _matching_distance(cost, length(qr1))
end
