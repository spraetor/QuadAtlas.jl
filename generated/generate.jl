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
# the numbering of the vertices);
# at most the degree `HIGHEST_DEGREE`, to limit the size of the files;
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

# The rules of these domains must be fully symmetric. This is not computed for prisms and pyramids.
const SYMMETRIC_DOMAINS = (:triangle, :tetrahedron, :quadrilateral, :hexahedron)

# Rules of higher degree are only in the database. The size of the files grows with the fourth power of the degree on the tetrahedron.
const HIGHEST_DEGREE = Dict(:triangle => 50, :tetrahedron => 21)

# The texts that must be included with the rules, from the source inventory
const NOTICES = Dict{String,String}(source["key"] => source["notice"]
  for source in QuadAtlas.load_file(joinpath(ROOT, "rules", "sources.yml")) if haskey(source, "notice"))

function isDUNE_rule(qr)
  domain = Symbol(domaintype(qr))
  isPI(qr) || return false
  return !(domain in SYMMETRIC_DOMAINS) || isFullySymmetric(qr) === true
end

generate(joinpath(ROOT, "ext", "dune.templ.hh"), RULES, joinpath(OUT, "dune");
  refOut = duneReferenceElement, filter = isDUNE_rule, precision = 64, credits = CREDITS, notices = NOTICES, highest_degree = HIGHEST_DEGREE)

generate(joinpath(ROOT, "ext", "julia.templ.jl"), RULES, joinpath(OUT, "julia");
  filter = isDUNE_rule, precision = 64, credits = CREDITS, notices = NOTICES, highest_degree = HIGHEST_DEGREE)
