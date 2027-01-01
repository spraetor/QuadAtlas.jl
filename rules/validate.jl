# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Check rule files of version 2:
#
#   julia --project=rules rules/validate.jl [--no-verify] [--changed=<commit>] [--part=<k>/<n>] [files or directories]
#
# Without arguments, all files in rules/compact, rules/published and, if available, rules/external are checked. With --no-verify, the quality and the
# accuracy are not computed. With --changed, they are not computed for large rules (see `is_large_rule`) whose files are the same as in this
# commit of the repository. This is for the workflow: these rules were verified when they were added. With
# --part=2/4, only the second of four parts of the files is checked, to use several processes. The exit code is 1 if there are problems.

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

# The files of the repository that are not the same as in `commit`, as absolute paths
function changed_files(commit, dir=@__DIR__)
  root = readchomp(`git -C $dir rev-parse --show-toplevel`)
  tracked = readlines(`git -C $root diff --name-only $commit --`)
  untracked = readlines(`git -C $root ls-files --others --exclude-standard`)
  return Set(realpath(path) for path in joinpath.(root, [tracked; untracked]) if isfile(path))
end

# Whether the quality and accuracy of a file are computed. `changed` is a set of paths, or `nothing` for all files
needs_verification(file, changed) = isnothing(changed) || !is_large_rule(file) || realpath(file) in changed

# Part `k` of `n` with the text "k/n". Files that are close to each other have a similar size, so they are in different parts.
function part_of(files, text)
  m = match(r"^(\d+)/(\d+)$", text)
  isnothing(m) && error("--part must be of the form 2/4")
  k, n = parse.(Int, m.captures)
  1 <= k <= n || error("there is no part $text")
  return files[k:n:end]
end

function main(args)
  options, paths = filter(startswith("--"), args), filter(!startswith("--"), args)
  unknown = filter(option -> option != "--no-verify" && !startswith(option, r"--(changed|part)="), options)
  isempty(unknown) || error("unknown option $(join(unknown, ", "))")
  commits = [chopprefix(option, "--changed=") for option in options if startswith(option, "--changed=")]
  changed = isempty(commits) ? nothing : changed_files(only(commits))
  files = rule_files(isempty(paths) ? [rule_roots(); PUBLISHED_RULES] : paths)
  for option in options
    startswith(option, "--part=") && (files = part_of(files, chopprefix(option, "--part=")))
  end
  failed = skipped = 0
  for file in files
    verify = !("--no-verify" in options) && needs_verification(file, changed)
    skipped += !verify
    errors = validateRule(file; verify)
    isempty(errors) && continue
    failed += 1
    println(file)
    foreach(error -> println("  ", error), errors)
  end
  println("$(length(files)) files checked, $failed with problems" * (skipped > 0 ? ", $skipped without quality and accuracy" : ""))
  return failed == 0
end

if abspath(PROGRAM_FILE) == @__FILE__
  main(ARGS) || exit(1)
end
