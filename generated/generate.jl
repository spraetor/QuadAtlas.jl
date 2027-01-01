# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Regenerate the files in `generated/` from the rule database.
#
#   julia --project=test/export -e 'using Pkg; Pkg.instantiate()'
#   julia --project=test/export generated/generate.jl
#
# The files contain only rules of `rules/compact`. With `QUADATLAS_EXTERNAL=1`, the rules of `rules/external` are used
# as well, and the files are written to `rules/external/generated`.
#
# Selection policy for DUNE: only PI rules (positive weights, all points strictly inside,
# by a margin of 1e-12, see `boundaryTolerance`); on simplices, squares and cubes the rules must be fully symmetric (independent of
# the numbering of the vertices) up to the degree
# `SYMMETRIC_UP_TO`, above which the database has no fully symmetric PI rules (triangle);
# fewest points per degree, ties broken by symmetry and then by the oldest original
# publication (see `default_chooser`). Every rule is verified before and after the transformation;
# rules that fail are skipped and listed in the summary printed at the end.
using QuadAtlas
using BibFormatter, BibInternal, BibParser, OteraEngine

const ROOT = joinpath(@__DIR__, "..")
# `include` is not defined in the module of test/golden/check_generated.jl
Base.include(@__MODULE__, joinpath(ROOT, "rules", "roots.jl"))
const EXTERNAL = get(ENV, "QUADATLAS_EXTERNAL", "0") == "1"
EXTERNAL && length(rule_roots()) < 2 && error("The rules in $EXTERNAL_RULES are missing")
const RULES = EXTERNAL ? rule_roots() : first(rule_roots())
const CREDITS = EXTERNAL ? credit_files() : credit_files()[1:1]
# Output directory; `test/golden/check_generated.jl` redirects it to a temporary directory.
const OUT = get(ENV, "QUADATLAS_GENERATED_DIR", EXTERNAL ? joinpath(EXTERNAL_RULES, "generated") : @__DIR__)

# Highest degree up to which a rule must be fully symmetric. This is not computed for prisms and pyramids.
const SYMMETRIC_UP_TO = Dict(:triangle => 24, :tetrahedron => typemax(Int), :quadrilateral => typemax(Int), :hexahedron => typemax(Int))
function isDUNE_rule(qr)
  isPI(qr) || return false
  maxdeg = get(SYMMETRIC_UP_TO, Symbol(domaintype(qr)), -1)
  qr.degree > maxdeg || isFullySymmetric(qr) === true
end

generate(joinpath(ROOT, "ext", "dune.templ.hh"), RULES, joinpath(OUT, "dune");
  refOut = duneReferenceElement, filter = isDUNE_rule, precision = 64, credits = CREDITS)

generate(joinpath(ROOT, "ext", "julia.templ.jl"), RULES, joinpath(OUT, "julia");
  filter = isDUNE_rule, precision = 64, credits = CREDITS)
