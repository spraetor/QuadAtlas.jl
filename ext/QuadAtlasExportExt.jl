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

import QuadAtlas: generate
using QuadAtlas: BROKEN_RULE_ACCURACY, _is_broken, region

include("generate_common.jl")
include("generate.jl")

end
