# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Check rule files of version 2:
#
#   julia --project=rules rules/validate.jl [--no-verify] [files or directories]
#
# Without arguments, all files in rules/compact, rules/published and, if available, rules/external are checked. With --no-verify, the quality and the
# accuracy are not computed. The exit code is 1 if there are problems.

using QuadAtlas
include("roots.jl")

function rule_files(paths)
  files = String[]
  for path in paths
    isdir(path) || (push!(files, path); continue)
    append!(files, joinpath(dir, f) for (dir, _, names) in walkdir(path) for f in names if endswith(f, ".yml"))
  end
  return sort!(files)
end

function main(args)
  verify = !("--no-verify" in args)
  paths = filter(!=("--no-verify"), args)
  files = rule_files(isempty(paths) ? [rule_roots(); PUBLISHED_RULES] : paths)
  failed = 0
  for file in files
    errors = validateRule(file; verify)
    isempty(errors) && continue
    failed += 1
    println(file)
    foreach(error -> println("  ", error), errors)
  end
  println("$(length(files)) files checked, $failed with problems")
  return failed == 0
end

if abspath(PROGRAM_FILE) == @__FILE__
  main(ARGS) || exit(1)
end
