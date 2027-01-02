# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Test

@testset "QuadAtlas.jl" begin
    include("atlas.jl")
    include("positional.jl")
    include("conical.jl")
    include("coverage.jl")
    include("barycentriccoordinates.jl")
    include("bases.jl")
    include("compactrule.jl")
    include("database.jl")
    include("diagnostics.jl")
    include("domain.jl")
    include("duplicates.jl")
    include("published.jl")
    include("frames.jl")
    include("geometry.jl")
    include("golden.jl")
    include("jacobi.jl")
    include("optimize.jl")
    include("orbitcoordinates.jl")
    include("orbitdetection.jl")
    include("orbitdocs.jl")
    include("overview.jl")
    include("quadraturerule.jl")
    include("readme_examples.jl")
    include("referenceelement.jl")
    include("refine.jl")
    include("rules.jl")
    include("rulefiles.jl")
    include("rulescripts.jl")
    include("sources.jl")
    include("symmetryorbits.jl")
    include("validate.jl")
    include("weights.jl")
end

# Run the tests of the extension. They include files with helper functions that have the same names as
# internal functions of the package, so they need their own module.
module ExportTests
  include(joinpath(@__DIR__, "..", "ext", "test", "runtest.jl"))
end
