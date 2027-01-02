# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Check the source inventory `sources.yml`, and compare it with the rule files, REUSE.toml and LICENSE-DATA.md.
#
#   julia --project=rules rules/sources.jl [--files]
#
# With --files, the checksums of the source files in rules/data are compared, too. These files are not published, so this is only possible
# where they exist. The exit code is 1 if there are problems. No file is changed.
#
# If a check fails because the files or the number of rules of a source have changed, review the source again. Then update its entry with the
# new date.

using SHA: sha256
using TOML: parsefile
using YAML: load_file
include("roots.jl")

const SOURCE_FILES = joinpath(@__DIR__, "data")
const DECISIONS = ("pending", "allowed", "allowed-with-conditions", "excluded")
const REQUIRED_FIELDS = ("key", "rules", "kind", "locator", "scope", "files", "sha256", "coefficients", "processing", "terms", "evidence",
  "decision", "basis", "reviewer", "date")
const OPTIONAL_FIELDS = ("doi", "url", "version", "marked_as", "conditions", "notice", "exceptions")
const KINDS = ("article", "supplement", "ancillary", "repository")

isallowed(decision) = decision in ("allowed", "allowed-with-conditions")

# The keys of the bib file with their DOI, or `nothing`
function _publication_dois(bib)
  dois, key = Dict{String,Union{String,Nothing}}(), ""
  for line in eachline(bib)
    entry = match(r"^\s*@\w+\s*\{\s*([^,\s]+)\s*,", line)
    doi = match(r"^\s*doi\s*=\s*[{\"]\s*([^}\"]+?)\s*[}\"]"i, line)
    isnothing(entry) || (key = String(entry[1]); dois[key] = nothing)
    isnothing(doi) || (dois[key] = String(doi[1]))
  end
  return dois
end

"The problems of a single entry, without any comparison with other files"
function check_entry(source, dois)
  problems = String[]
  missing_fields = filter(field -> !haskey(source, field), collect(REQUIRED_FIELDS))
  isempty(missing_fields) || return ["missing fields: $(join(missing_fields, ", "))"]
  unknown = sort!(collect(setdiff(keys(source), REQUIRED_FIELDS, OPTIONAL_FIELDS)))
  isempty(unknown) || push!(problems, "unknown fields: $(join(unknown, ", "))")
  text(field) = source[field] isa AbstractString && !isempty(strip(source[field]))
  for field in ("locator", "scope", "processing", "basis", "reviewer")
    text(field) || push!(problems, "$field is empty")
  end
  source["rules"] isa Int && source["rules"] >= 0 || push!(problems, "rules is not a number of files")
  source["kind"] in KINDS || push!(problems, "unknown kind $(source["kind"])")
  source["coefficients"] in ("source", "own-computation") || push!(problems, "coefficients must be source or own-computation")
  isnothing(source["terms"]) || text("terms") || push!(problems, "terms is empty, use null if there are none")
  source["files"] isa AbstractVector && !isempty(source["files"]) || push!(problems, "files is empty")
  occursin(r"^[0-9a-f]{64}$", string(source["sha256"])) || push!(problems, "sha256 is not a checksum")
  occursin(r"^\d{4}-\d\d-\d\d$", string(source["date"])) || push!(problems, "date is not of the form 2027-01-31")
  if !haskey(dois, source["key"])
    push!(problems, "not in references.bib")
  elseif get(source, "doi", nothing) != dois[source["key"]]
    push!(problems, "the doi is not the one in references.bib")
  end
  haskey(source, "doi") || haskey(source, "url") || push!(problems, "neither doi nor url")

  decision = source["decision"]
  decision in DECISIONS || push!(problems, "unknown decision $decision")
  decision == "allowed-with-conditions" && isempty(something(get(source, "conditions", nothing), [])) &&
    push!(problems, "the conditions are missing")
  decision == "allowed-with-conditions" && !(haskey(source, "notice") && text("notice")) && push!(problems, "the notice is missing")
  decision == "allowed-with-conditions" && isnothing(source["terms"]) && push!(problems, "conditions, but no terms")
  source["rules"] == 0 || haskey(source, "marked_as") || push!(problems, "marked_as is missing")
  for exception in get(source, "exceptions", [])
    all(field -> haskey(exception, field), ("rule", "decision", "basis")) || (push!(problems, "incomplete exception"); continue)
    startswith(exception["rule"], source["key"] * "/") || push!(problems, "the exception $(exception["rule"]) is of another source")
    exception["decision"] in DECISIONS || push!(problems, "unknown decision $(exception["decision"]) of $(exception["rule"])")
  end
  return problems
end

_rule_names(dir) = sort!([replace(relpath(joinpath(d, f), dir)[1:end-4], '\\' => '/') for (d, _, files) in walkdir(dir) for f in files if endswith(f, ".yml")])

"Compare the inventory with the directories of rules in `root`. In a `public` collection, each rule must be allowed"
function check_rules(sources, root; public)
  problems = String[]
  source_of = Dict(source["key"] => source for source in sources)
  names = _rule_names(root)
  count_of = Dict{String,Int}()
  for name in names
    key = String(first(split(name, '/')))
    count_of[key] = get(count_of, key, 0) + 1
    haskey(source_of, key) || continue
    decision = source_of[key]["decision"]
    for exception in get(source_of[key], "exceptions", [])
      exception["rule"] == name && (decision = exception["decision"])
    end
    decision == "excluded" && push!(problems, "$name: the decision is excluded")
    public && decision != "excluded" && !isallowed(decision) && push!(problems, "$name: in the public collection, but the decision is $decision")
  end
  append!(problems, "$key: no entry in the inventory" for key in sort!(collect(setdiff(keys(count_of), keys(source_of)))))
  for source in sources
    n = get(count_of, source["key"], 0)
    n == source["rules"] || push!(problems, "$(source["key"]): $n rules, but the inventory has $(source["rules"]). Review the source again")
    append!(problems, "$(e["rule"]): there is an exception, but no such file" for e in get(source, "exceptions", []) if !(e["rule"] in names))
  end
  return problems
end

# The sources in the rule files of a directory with any structure
function _references(dir)
  files = [joinpath(d, f) for (d, _, fs) in walkdir(dir) for f in fs if endswith(f, ".yml")]
  texts = [file => match(r"^\s*reference:\s*['\"]?(\w+)"m, read(file, String)) for file in files]
  return [file => String(m[1]) for (file, m) in texts if !isnothing(m)]
end

"Rule files outside of the collection, for example the data of the tests, must be from allowed sources, too"
function check_examples(sources, dir)
  decisions = Dict(source["key"] => source["decision"] for source in sources)
  return ["$(relpath(file, dir)): the decision for $key is $(get(decisions, key, "missing"))" for (file, key) in _references(dir)
    if !isallowed(get(decisions, key, "missing"))]
end

"Compare the license of the directories `<prefix><key>/**` in REUSE.toml with the field `marked_as`"
function check_reuse(sources, file, prefixes)
  problems, licenses = String[], Dict{String,String}()
  for annotation in parsefile(file)["annotations"], path in vcat(annotation["path"])
    licenses[path] = annotation["SPDX-License-Identifier"]
  end
  for source in sources, prefix in prefixes
    source["rules"] == 0 && continue
    path = "$prefix$(source["key"])/**"
    license = get(licenses, path, nothing)
    license == source["marked_as"] || push!(problems, "$path: $(something(license, "nothing")) in $(basename(file)), but $(source["marked_as"]) in the inventory")
  end
  return problems
end

# The rows of the tables in a section: the keys in the first column, and the other columns
function _source_rows(file, section)
  rows, active = Tuple{Vector{String},Vector{String}}[], isnothing(section)
  for line in eachline(file)
    isnothing(section) || !startswith(line, "## ") || (active = strip(line[4:end]) == section)
    active && startswith(line, "| `") || continue
    cells = strip.(split(strip(line, [' ', '|']), " | "))
    push!(rows, ([String(m[1]) for m in eachmatch(r"`(\w+)`", cells[1])], String.(cells[2:end])))
  end
  return rows
end

"Compare the tables of LICENSE-DATA.md with the inventory. With `marked`, the last column is the field `marked_as`"
function check_notice(sources, file, section; marked)
  problems, used = String[], filter(source -> source["rules"] > 0, sources)
  source_of = Dict(source["key"] => source for source in used)
  listed = String[]
  for (keys, cells) in _source_rows(file, section)
    append!(listed, keys)
    all(key -> haskey(source_of, key), keys) || continue
    n = sum(key -> source_of[key]["rules"], keys)
    cells[1] == string(n) || push!(problems, "$(join(keys, ", ")): $(cells[1]) rules in $(basename(file)), but $n in the inventory")
    marked || continue
    append!(problems, "$key: $(cells[end]) in $(basename(file)), but $(source_of[key]["marked_as"]) in the inventory"
      for key in keys if strip(cells[end], '`') != source_of[key]["marked_as"])
  end
  append!(problems, "$key: not in $(basename(file))" for key in sort!(collect(setdiff(keys(source_of), listed))))
  append!(problems, "$key: in $(basename(file)), but without rules in the inventory" for key in sort!(collect(setdiff(listed, keys(source_of)))))
  allunique(listed) || push!(problems, "a source is listed twice in $(basename(file))")
  return problems
end

"""
    source_checksum(files, dir)

The SHA-256 of a single file, or of the sorted list with a line `<checksum>  <path>` for each file. Directories stand for all
files in them, except for hidden ones. The paths are relative to `dir`. The result is `nothing` if something is missing.
"""
function source_checksum(files, dir)
  checksum(path) = bytes2hex(open(sha256, path))
  paths = String[]
  for file in joinpath.(dir, files)
    isdir(file) ? append!(paths, joinpath(d, f) for (d, _, fs) in walkdir(file) for f in fs if !startswith(f, '.')) :
      isfile(file) ? push!(paths, file) : return nothing
  end
  length(paths) == 1 && return checksum(only(paths))
  return bytes2hex(sha256(join("$(checksum(path))  $(replace(relpath(path, dir), '\\' => '/'))\n" for path in sort!(paths))))
end

function check_files(sources, dir)
  problems = String[]
  for source in sources
    checksum = source_checksum(source["files"], dir)
    isnothing(checksum) ? push!(problems, "$(source["key"]): source files are missing") :
      checksum == source["sha256"] || push!(problems, "$(source["key"]): the source files have changed. Review the source again")
  end
  return problems
end

function check_sources(; files=false)
  root = joinpath(@__DIR__, "..")
  dois = _publication_dois(joinpath(root, "references.bib"))
  sources = load_file(joinpath(@__DIR__, "sources.yml"))
  external_file = joinpath(EXTERNAL_RULES, "sources.yml")
  external = isfile(external_file) ? load_file(external_file) : empty(sources)
  isdir(joinpath(EXTERNAL_RULES, "compact")) && !isfile(external_file) && return sources, ["rules/external has no sources.yml"]

  all_sources = [sources; external]
  problems = ["$(get(source, "key", "?")): $problem" for source in all_sources for problem in check_entry(source, dois)]
  isempty(problems) || return all_sources, problems
  allunique(source["key"] for source in all_sources) || push!(problems, "a source has two entries")

  notice = joinpath(root, "LICENSE-DATA.md")
  append!(problems, check_rules(sources, joinpath(@__DIR__, "compact"); public=true))
  append!(problems, check_reuse(sources, joinpath(root, "REUSE.toml"), ("rules/compact/", "rules/published/")))
  append!(problems, check_notice(sources, notice, "Sources"; marked=true))
  append!(problems, check_examples(all_sources, joinpath(root, "test", "data")))
  if !isempty(external)
    append!(problems, check_rules(external, joinpath(EXTERNAL_RULES, "compact"); public=false))
    append!(problems, check_reuse(external, joinpath(EXTERNAL_RULES, "REUSE.toml"), ("compact/",)))
    append!(problems, check_notice(external, notice, "Rules under review"; marked=false))
    append!(problems, check_notice(external, joinpath(EXTERNAL_RULES, "LICENSE-DATA.md"), nothing; marked=false))
  end
  files && append!(problems, check_files(all_sources, SOURCE_FILES))
  return all_sources, problems
end

function main(args)
  sources, problems = check_sources(files="--files" in args)
  foreach(println, problems)
  decisions = ["$(count(source -> get(source, "decision", "") == decision, sources)) $decision" for decision in DECISIONS]
  println("$(length(sources)) sources ($(join(decisions, ", "))), $(length(problems)) problems")
  return isempty(problems)
end

if abspath(PROGRAM_FILE) == @__FILE__
  main(ARGS) || exit(1)
end
