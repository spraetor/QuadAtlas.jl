# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Documenter
using DocumenterCitations

include(joinpath(@__DIR__, "keylabels.jl"))
include(joinpath(@__DIR__, "generate_rule_overview.jl"))
include(joinpath(@__DIR__, "orbit_figures.jl"))

generate_rule_overview(
    joinpath(@__DIR__, "..", "rules", "compact"),
    joinpath(@__DIR__, "src", "rules"),
)

generate_orbit_figures(joinpath(@__DIR__, "src", "assets", "orbits"))

DocMeta.setdocmeta!(QuadAtlas, :DocTestSetup, :(using QuadAtlas); recursive=true)
bib = CitationBibliography(joinpath(@__DIR__, "..", "references.bib"); style=:keylabels)

makedocs(;
    modules=[QuadAtlas],
    authors="Simon Praetorius <simon.praetorius@tu-dresden.de> and contributors",
    plugins=[bib],
    sitename="QuadAtlas.jl",
    format=Documenter.HTML(;
        canonical="https://spraetor.github.io/QuadAtlas.jl/stable",
        edit_link="main",
        assets=String[],
        size_threshold_warn=200 * 1024,
        size_threshold=512 * 1024,
    ),
    pages=[
        "Home" => "index.md",
        "Tutorial" => "tutorial.md",
        "Generate code" => "generate.md",
        "Rules" => [
            "Overview" => "rules/index.md",
            "Point" => "rules/point.md",
            "Line" => "rules/line.md",
            "Triangle" => "rules/triangle.md",
            "Quadrilateral" => "rules/quadrilateral.md",
            "Tetrahedron" => "rules/tetrahedron.md",
            "Hexahedron" => "rules/hexahedron.md",
            "Prism" => "rules/prism.md",
            "Pyramid" => "rules/pyramid.md",
        ],
        "Work on the database" => [
            "Guide" => "database.md",
            "File format" => "format.md",
            "Symmetry orbits" => "orbits.md",
        ],
        "Bibliography" => "bibliography.md",
        "API" => "api.md",
    ],
)

deploydocs(;
    repo="github.com/spraetor/QuadAtlas.jl",
    devbranch="main",
    versions=["stable" => "v^", "v#.#", "dev" => "dev"],
)
