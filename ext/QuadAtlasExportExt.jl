# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

module QuadAtlasExportExt

using Base: Filesystem
using Printf: @sprintf
using QuadAtlas
using OteraEngine
import BibParser
import BibInternal
import BibFormatter

import QuadAtlas: default_chooser, generate, generate_rule_overview
using QuadAtlas: BROKEN_RULE_ACCURACY, RuleEntry, _credit_table, _default_credits, _entry_id, _first_publications, _is_broken

include("generate_common.jl")
include("generate.jl")
include("generate_rule_overview.jl")

end
