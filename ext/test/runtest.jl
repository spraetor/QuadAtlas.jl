# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Test
include(joinpath(@__DIR__, "..", "generate_common.jl"))
include(joinpath(@__DIR__, "..", "..", "docs", "generate_rule_overview.jl"))

@testset "QuadAtlasExportExt.jl" begin
    include("common.jl")
    include("dune.jl")
end
