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
