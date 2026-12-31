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
using QuadAtlas: BROKEN_RULE_ACCURACY, _is_broken

include("generate_common.jl")
include("generate.jl")
include("generate_rule_overview.jl")

end
