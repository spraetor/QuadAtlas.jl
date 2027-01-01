# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Write the index files with the properties of all rules, which are used by `RuleAtlas`.
#
#   julia --project=rules rules/index.jl [--check]
#
# The files are `rules/index.tsv` and, if available, `rules/external/index.tsv`. Run this script after a change of rule files, of `credits.yml` or
# of `references.bib`. With --check, no file is changed, and the exit code is 1 if an index is not up to date.

using QuadAtlas
include("roots.jl")

# Returns whether the index of the directory was up to date
function update_index(root; check::Bool=false)
  file = QuadAtlas._index_file(root)
  return mktempdir() do dir
    new = joinpath(dir, "index.tsv")
    QuadAtlas._write_index(root; file=new)
    old_lines, new_lines = isfile(file) ? readlines(file) : String[], readlines(new)
    changed = symdiff(old_lines, new_lines)
    uptodate = old_lines == new_lines
    println(relpath(file, joinpath(@__DIR__, "..")), ": ", length(new_lines) - 1, " rules, ", uptodate ? "up to date" : check ? "not up to date" : "updated")
    check && foreach(id -> println("  ", id), unique(first(split(line, '\t')) for line in changed))
    uptodate || check || cp(new, file; force=true)
    return uptodate
  end
end

function main(args)
  check = "--check" in args
  uptodate = [update_index(root; check) for root in rule_roots()]
  return !check || all(uptodate)
end

if abspath(PROGRAM_FILE) == @__FILE__
  main(ARGS) || exit(1)
end
