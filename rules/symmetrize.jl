# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Printf: @sprintf

# Re-express triangle rules that are stored with less symmetric orbits (e.g. as a list of
# general points) by the fully symmetric orbits S3, S21 and S111, if the rule is fully
# symmetric: every point must belong to a complete orbit of the symmetry group of the
# triangle whose points carry the same weight, up to `tol`.
#
# A rule that is not fully symmetric is left unchanged. The rewritten rule has the
# accuracy of the published data; refine it afterwards (see `refine.jl`), which then
# keeps the symmetry exactly:
#
#   julia --project=rules rules/symmetrize.jl rules/external/compact/LL24/triangle/gauss/*.yml

const NOTE = "symmetry orbits detected from the published points"

# The kinds of orbits that are invariant under all permutations of the vertices.
const SYMMETRIC_KINDS = Tuple(orbitKind(Triangle(), name) for name in (:s3, :s21, :s111))

"""
    fully_symmetric_rule(qr; tol)

The compact rule with fully symmetric orbits only, or `nothing` if the rule on a triangle is
not fully symmetric.
"""
function fully_symmetric_rule(qr::QuadratureRule; tol)
  try
    return compact(qr; kinds=SYMMETRIC_KINDS, point_tol=tol)
  catch e
    e isa ArgumentError || rethrow()
    return nothing
  end
end

_orbit_counts(rule::CompactQuadratureRule) =
  join(("$(orbitName(k)): $(n)" for k in orbitCatalog(rule.domain) for n in (count(b -> b.kind == k, eachorbit(rule)),) if n > 0), ", ")

function symmetrize_rule_file(path::AbstractString; tol=1e-10, dry_run::Bool=false)
  setprecision(BigFloat, 256) do
    record, rule = readRule(BigFloat, path)
    rule.domain isa Triangle || return :skipped
    all(b -> b.kind in SYMMETRIC_KINDS, eachorbit(rule)) && return :symmetric
    qr = expand(rule)
    new = fully_symmetric_rule(qr; tol=BigFloat(tol))
    isnothing(new) && return :asymmetric

    before, after = quadratureAccuracy(qr), quadratureAccuracy(expand(new))
    if after > max(100 * before, big"1e-10")
      println(@sprintf("FAILED      %s  %.3e -> %.3e", path, Float64(before), Float64(after)))
      return :failed
    end
    dry_run || writeRule(path, RuleRecord(record, new; note=NOTE, digits=33), new)
    println(@sprintf("SYMMETRIZED %s  %s -> %s", path, _orbit_counts(rule), _orbit_counts(new)))
    return :symmetrized
  end
end

if abspath(PROGRAM_FILE) == @__FILE__
  for path in ARGS
    symmetrize_rule_file(path)
  end
end
