# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The directories with rule files. `rules/external` is a separate repository with rules whose terms
# of reuse are under review. It is not public and usually missing, see LICENSE-DATA.md.

const EXTERNAL_RULES = joinpath(@__DIR__, "external")

rule_roots() = filter(isdir, [joinpath(@__DIR__, "compact"), joinpath(EXTERNAL_RULES, "compact")])

# The numbers of the sources before the refinement, with the same file names as in `rules/compact`
const PUBLISHED_RULES = joinpath(@__DIR__, "published")

# The files with the first publications of the rules
credit_files() = filter(isfile, [joinpath(@__DIR__, "credits.yml"), joinpath(EXTERNAL_RULES, "credits.yml")])

# Whether the verification of a rule takes long, from about a second to a minute. It needs the values of all polynomials in all points. The
# numbers are taken from the path `<domain>/<degree>-<points>[-<variant>].yml`.
const LARGE_RULE = 1_000_000
function is_large_rule(path::AbstractString)
  domain, name = splitpath(path)[end-1:end]
  m = match(r"^(\d+)-(\d+)", name)
  isnothing(m) && return false
  degree, npoints = parse.(Int, m.captures)
  d = domain in ("triangle", "quadrilateral") ? 2 : 3
  return npoints * binomial(degree + d, d) > LARGE_RULE
end
