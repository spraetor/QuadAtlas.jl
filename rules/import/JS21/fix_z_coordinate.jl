# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Map the z-coordinate of the pyramid rules by Jaskowiec and Sukumar [JS21] from [0,1]
# to [-1,1], the height of the reference pyramid of this package.
#
# Input:  a directory `dir` with rule files in the coordinates of the paper.
# Output: `fix_z_coordinate(dir)` overwrites these files, without their weights.
#
# The rules in rules/external/compact/JS21/pyramid are already mapped. A second run would move the
# points to wrong positions, hence `dir` has no default.

using QuadAtlas
using Base: Filesystem

function fix_z_coordinate(dir::AbstractString)
  counter = 0
  for (root, _, files) in Filesystem.walkdir(dir)
    for file in (f for f in files if !startswith(f,"_") && endswith(f, ".yml"))
      println("Parsing '$(joinpath(root, file))'")
      record, cqr = readRule(BigFloat, joinpath(root, file))

      orbits = map(eachorbit(cqr)) do block
        x, y, z = first(expand(block))
        OrbitBlock(block.kind, compact(block.kind, [x, y, 2*z-1]))
      end
      fixed = CompactQuadratureRule(cqr.domain, cqr.degree, orbits)
      writeRule(joinpath(root, file), RuleRecord(record, fixed), fixed)
    end
  end
end
