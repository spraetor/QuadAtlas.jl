# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using QuadAtlas: catalogName
using Test

module OrbitFigures
  include(joinpath(@__DIR__, "..", "docs", "orbit_figures.jl"))
end

# The tables in docs/src/orbits.md are written by hand. Compare them with the catalog.
@testset "Documentation of the symmetry orbits" begin
  docs = joinpath(@__DIR__, "..", "docs", "src")
  sections = split(read(joinpath(docs, "orbits.md"), String), r"^## "m)
  @test occursin(catalogName(Triangle()), first(sections))
  figures = String[]

  @testset "$(nameof(typeof(Ω)))" for Ω in OrbitFigures.ORBIT_DOMAINS
    section = only(filter(startswith(string(nameof(typeof(Ω)), "\n")), sections))
    order = parse(Int, match(r"Symmetry group:.*?\((\d+)\)", section)[1])
    push!(figures, OrbitFigures.figure_name(Ω))
    @test occursin("(assets/orbits/$(last(figures)))", section)

    rows = [strip.(split(strip(l, ['|', ' ']), " | ")) for l in split(section, "\n") if startswith(l, "| `") && count("|", l) == 9]
    catalog = orbitCatalog(Ω)
    legacy = QuadAtlas.legacyOrbitKinds(Ω)
    @test length(rows) == length(catalog)
    for (row, kind) in zip(rows, catalog)
      name, index, parameters, size, _, _, stabilizer = row
      push!(figures, OrbitFigures.figure_name(Ω, kind))
      @test occursin("(assets/orbits/$(last(figures)))", section)
      @test name == "`$(orbitName(kind))`"
      @test index == something(findfirst(==(kind), collect(legacy)), "–") |> string
      @test parse(Int, parameters) == nparams(kind)
      @test parse(Int, size) == multiplicity(kind)
      if stabilizer != "–"
        @test parse(Int, match(r"\((\d+)\)$", stabilizer)[1]) * multiplicity(kind) == order
      end
    end
  end

  mktempdir() do dir
    OrbitFigures.generate_orbit_figures(dir)
    @test sort(readdir(dir)) == sort(figures)
    @test sort(readdir(joinpath(docs, "assets", "orbits"))) == sort(figures)
    @test all(f -> endswith(read(joinpath(dir, f), String), "</svg>\n"), figures)
  end
end
