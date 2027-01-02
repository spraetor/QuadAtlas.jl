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
# publication (see `findRule`). Every selected rule is verified before and after the transformation;
# rules that fail are skipped and listed in the summary printed at the end.
using QuadAtlas
using BibFormatter, BibInternal, BibParser, OteraEngine

const ROOT = joinpath(@__DIR__, "..")
# `include` is not defined in the module of test/golden/check_generated.jl
Base.include(@__MODULE__, joinpath(ROOT, "rules", "roots.jl"))
const EXTERNAL = get(ENV, "QUADATLAS_EXTERNAL", "0") == "1"
EXTERNAL && length(rule_roots()) < 2 && error("The rules in $EXTERNAL_RULES are missing")
const ATLAS = RuleAtlas((EXTERNAL ? rule_roots() : rule_roots()[1:1])...)
# Output directory; `test/golden/check_generated.jl` redirects it to a temporary directory.
const OUT = get(ENV, "QUADATLAS_GENERATED_DIR", EXTERNAL ? joinpath(EXTERNAL_RULES, "generated") : @__DIR__)

# The rules of these domains must be fully symmetric. This is not computed for prisms and pyramids.
const SYMMETRIC_DOMAINS = (:triangle, :tetrahedron, :quadrilateral, :hexahedron)

# Rules of higher degree are only in the database. The size of the files grows with the fourth power of the degree in 3D.
const HIGHEST_DEGREE = Dict(:triangle => 50, :quadrilateral => 51, :tetrahedron => 21, :hexahedron => 21, :prism => 21, :pyramid => 21)

const DOMAINS = [Ω() for Ω in Base.uniontypes(QuadAtlas.AllDomains)]
const SELECTION = mapreduce(vcat, DOMAINS) do domain
  name = Symbol(domain)
  selectRules(ATLAS, domain; quality=:PI, symmetric = name in SYMMETRIC_DOMAINS ? true : :any,
    filter = info -> info.degree <= get(HIGHEST_DEGREE, name, typemax(Int)))
end

generate(joinpath(ROOT, "ext", "dune.templ.hh"), SELECTION, joinpath(OUT, "dune"); domains = DOMAINS,
  refOut = duneReferenceElement, precision = 64)

generate(joinpath(ROOT, "ext", "julia.templ.jl"), SELECTION, joinpath(OUT, "julia"); domains = DOMAINS, precision = 64)
