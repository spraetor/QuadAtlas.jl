# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The directories with rule files. `rules/external` is a separate repository with rules whose terms
# of reuse are under review. It is not public and usually missing, see LICENSE-DATA.md.

const EXTERNAL_RULES = joinpath(@__DIR__, "external")

rule_roots() = filter(isdir, [joinpath(@__DIR__, "compact"), joinpath(EXTERNAL_RULES, "compact")])
