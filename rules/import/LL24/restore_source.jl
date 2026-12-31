# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Replace the points and weights of Gauss-Lobatto rules of Liu and Liu [LL24] by the published ones.
# The orbits in the files do not change.
#
# Input:  GaussLobattoNodesTriH.m, supplement of the article. It is not in this repository.
# Output: the given rule files, which must have a locator `GaussLobattoNodesTriH(n, nh)`. The script was
#         applied to 176 files, in which an optimization had replaced the weights by other ones.
#
#   julia --project=. rules/import/LL24/restore_source.jl GaussLobattoNodesTriH.m rules/external/compact/LL24/triangle/<file>.yml ...

using QuadAtlas

# The digits of the source are kept, 1-x-y and 2w are rounded to this number of digits.
const DIGITS = 17

# The notes of the rules that are wrong in the source
const NOTES = Dict(
  (15, 5) => "the published rule is exact up to degree 10 only",
  (20, 8) => "the published rule is exact up to degree 14 only",
  (26, 8) => "the published weights do not sum up to the area of the triangle",
)

# Rows (x, y, w) of all tables, by (n, nh)
function read_tables(file::AbstractString)
  tables = Dict{NTuple{2,Int},Vector{NTuple{3,BigFloat}}}()
  n = nh = -1
  rows = nothing
  for line in eachline(file)
    m = match(r"^(\s*)case (\d+)", line)
    if !isnothing(m)
      length(m[1]) == 4 ? (n = parse(Int, m[2])) : (nh = parse(Int, m[2]))
      continue
    end
    if occursin("xyc=[", line)
      rows = tables[(n, nh)] = NTuple{3,BigFloat}[]
      line = last(split(line, '['))
    end
    isnothing(rows) && continue
    numbers = split(first(split(line, ']')), r"[,;\s]+"; keepempty=false)
    push!(rows, Tuple(parse.(BigFloat, numbers)))
    occursin(']', line) && (rows = nothing)
  end
  return tables
end

# Barycentric coordinates and weight relative to the area. Coordinates that are zero up to rounding are 0.
function convert_row((x, y, w))
  λ = map(c -> abs(c) < 1e-15 ? zero(c) : abs(c - 1) < 1e-15 ? one(c) : c, (1 - x - y, x, y))
  return λ, 2w
end

function restore_rule(file::AbstractString, tables)
  record, rule = readRule(BigFloat, file)
  n, nh = parse.(Int, match(r"^GaussLobattoNodesTriH\((\d+), (\d+)\)$", record.locator).captures)
  rows = convert_row.(tables[(n, nh)])
  used = Int[]
  mean(xs) = sum(xs) / length(xs)

  orbits = map(eachorbit(rule)) do block
    name = orbitName(block.kind)
    name in (:m23, :plain) || error("$file: orbits of kind $name are not supported")
    a, b = block.params
    c = 1 - a - b
    # the points of the orbit, and how to exchange the coordinates to get the first one
    images = name === :plain ? [((a, b, c), identity)] : [((a, b, c), identity), ((a, c, b), λ -> (λ[1], λ[3], λ[2]))]
    found = map(images) do (λ, sort_back)
      distance, i = findmin(row -> maximum(abs, row[1] .- λ), rows)
      distance < 1e-9 || error("$file: no row for the point $(Float64.(λ))")
      push!(used, i)
      return sort_back(rows[i][1]), rows[i][2]
    end
    params = Tuple(mean([λ[k] for (λ, _) in found]) for k in 1:2)
    return OrbitBlock(block.kind, params, mean([w for (_, w) in found]))
  end
  sort(used) == eachindex(rows) || error("$file: the orbits do not match the rows of the table")

  restored = CompactQuadratureRule(rule.domain, rule.degree, collect(orbits))
  note = get(NOTES, (n, nh), nothing)
  status = isnothing(note) ? "published" : "broken"
  new = RuleRecord(record, restored; status, note, digits=DIGITS)
  writeRule(file, new, restored)
  println(basename(file), "  ", record.quality, " ", record.accuracy, " -> ", new.quality, " ", new.accuracy)
end

if abspath(PROGRAM_FILE) == @__FILE__
  tables = read_tables(first(ARGS))
  foreach(file -> restore_rule(file, tables), ARGS[2:end])
end
