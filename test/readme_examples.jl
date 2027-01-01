# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Test
include("readme_blocks.jl")

# Run the examples as they are in the README, in an empty directory. So they cannot depend on the
# directory of the repository.
@testset "README examples" begin
  # Not executed: the installation, examples with the extension (see test/export/runtests.jl), and the
  # part of generated/generate.jl
  examples = filter(code -> !occursin(r"Pkg\.add|using OteraEngine|isDUNE_rule", code), readme_examples())
  @test length(examples) == 10
  @testset "Example $i" for (i, code) in enumerate(examples)
    mktempdir() do dir
      cd(dir) do
        include_string(Module(), code, "README.md")
        files = readdir(dir)
        @test isempty(files) == !occursin("writeRule", code)
        @test all(file -> isempty(validateRule(file)), files)
      end
    end
  end
end
