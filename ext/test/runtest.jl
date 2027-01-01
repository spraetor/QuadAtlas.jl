# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Test
include(joinpath(@__DIR__, "..", "generate_common.jl"))
using QuadAtlas: region, _format_accuracy, _format_orbits, _format_source

@testset "QuadAtlasExportExt.jl" begin
    include("common.jl")
    include("dune.jl")
end
