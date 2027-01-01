# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Convert the rule files in rules/compact from version 1 to version 2 of the format, see
# docs/src/format.md. The points and weights do not change.
#
#   julia --project=rules -t 4 rules/migrate_v2.jl --dry-run
#   julia --project=rules -t 4 rules/migrate_v2.jl
#
# The files get new names, and some duplicates are removed. The paths in test/golden/rules.tsv are
# changed in the same way, but not the fingerprints. The script does nothing for files that already
# have version 2.

using QuadAtlas
using QuadAtlas: BROKEN_RULE_ACCURACY, _with_digits, _format_number
using YAML: load_file

const ROOT = joinpath(@__DIR__, "compact")
const GOLDEN = joinpath(@__DIR__, "..", "test", "golden", "rules.tsv")

# Removed files: the same rule is stored in another file, or (.opt) it is the result of an
# optimization that is another rule, or that has not converged.
const REMOVED = Dict(
  "LJ75/5-7.yml" => "same rule as Pap15 5-7 and WV15 5-7",
  "LJ75/6-12.yml" => "same rule as Pap15 6-12",
  "LL24/triangle/hierarchic-gauss-lobatto/hgl_n26_nh7_13-103.opt.yml" => "not exact, error 1e-2",
  "TWB05/triangle/7-15.opt.yml" => "result of an optimization, TWB05 7-15 is kept",
  "TWB05/triangle/14-45.opt.yml" => "result of an optimization, TWB05 14-45 is kept",
)

include("accept.jl")   # SOURCE_DIGITS

const NOTES = Dict(
  "LL24/triangle/11-57-hgl-n15-nh5.yml" => "the published rule is exact up to degree 10 only; the weights are replaced by computed ones",
  "LL24/triangle/15-93-hgl-n20-nh8.yml" => "the published rule is exact up to degree 14 only; the weights are replaced by computed ones",
  "LL24/triangle/14-110-hgl-n26-nh8.yml" => "the published weights do not sum up to the area; they are replaced by computed ones",
  "XG10/hexahedron/5-13.yml" => "the published points do not give a rule of degree 5; the published weights do not sum up to the volume and are replaced by computed ones",
)

# The new path of a rule file, its family and its locator.
function new_location(path, reference)
  parts = split(path, '/')
  name = String(chopsuffix(parts[end], ".yml"))
  domain = length(parts) == 2 ? "triangle" : get(Dict("tri" => "triangle", "tet" => "tetrahedron"), parts[2], parts[2])
  family, locator = String[], nothing
  if (m = match(r"^gauss_((\d+)-\d+)$", name)) !== nothing
    name, family, locator = "$(m[1])-gauss", ["gauss"], "GaussNodesTriHp($(m[2]))"
  elseif (m = match(r"^gl_n(\d+)_(\d+-\d+)$", name)) !== nothing
    name, family, locator = "$(m[2])-gl-n$(m[1])", ["gauss-lobatto"], "GaussLobattoNodesTriH($(m[1]), 0)"
  elseif (m = match(r"^hgl_n(\d+)_nh(\d+)_(\d+-\d+)$", name)) !== nothing
    name, family, locator = "$(m[3])-hgl-n$(m[1])-nh$(m[2])", ["hierarchical-gauss-lobatto"], "GaussLobattoNodesTriH($(m[1]), $(m[2]))"
  elseif (m = match(r"^(analytic|fullsymmetry|rotationalsymmetry)_(\d+-\d+)$", name)) !== nothing
    name = String(m[2])
  end
  reference == "Pap15" && (family = ["analytic"])
  return "$reference/$domain/$name.yml", family, locator
end

# The status and the note
function new_status(path, record, rule, accuracy)
  # the precision and the number of digits are given by other fields
  note = record.note
  if note !== nothing
    note = replace(note, r", stored with \d+ digits" => "")
  end
  if accuracy > BROKEN_RULE_ACCURACY
    return "broken", NOTES[path]
  end
  was_refined = note !== nothing && occursin("refined in", note)
  digits = get(SOURCE_DIGITS, record.reference, typemax(Int) - 4)
  more_digits = any(p -> parse(BigFloat, _format_number(p, digits)) != p, digits > 100 ? BigFloat[] : orbitParameters(rule))
  was_refined |= more_digits && accuracy < exp10(-Float64(digits + 4))
  was_refined |= record.reference == "Gun75"   # the old import script solved the moment equations
  return was_refined ? "refined" : "published", note
end

# One file, returns the new path, the text and the record.
function convert_rule(path)
  data = load_file(joinpath(ROOT, path))
  haskey(data, "schema") && return nothing
  record, rule = readRule(BigFloat, data)
  new_path, family, locator = new_location(path, record.reference)
  _with_digits(record.digits) do
    checked = RuleRecord(record, rule; family, locator)
    original = filter(!=(record.reference), record.original)
    status, note = new_status(new_path, record, rule, checked.accuracy)
    new = RuleRecord(; reference=record.reference, original, locator, family, status, note,
                     quality=checked.quality, accuracy=checked.accuracy, digits=record.digits)
    text = ruleText(new, rule)
    # the text must describe exactly the same rule
    record2, rule2 = readRule(BigFloat, YAML_load(text))
    @assert record2 == new
    @assert orbitParameters(rule2) == orbitParameters(rule) && orbitWeights(rule2) == orbitWeights(rule)
    @assert last(split(new_path, '/')) |> startswith("$(rule.degree)-$(sum(b -> multiplicity(b.kind), eachorbit(rule)))")
    return (; path, new_path, text, record=new, old_quality=data["quality"])
  end
end
YAML_load(text) = mktemp((file, io) -> (write(io, text); close(io); load_file(file)))

function print_counts(title, items)
  println(title)
  for key in sort(unique(items))
    println("  ", rpad(count(==(key), items), 5), key)
  end
end

function main(args)
  dry_run = "--dry-run" in args
  files = sort([replace(relpath(joinpath(dir, f), ROOT), '\\' => '/') for (dir, _, names) in walkdir(ROOT) for f in names if endswith(f, ".yml")])
  removed = filter(f -> haskey(REMOVED, f), files)
  files = setdiff(files, removed)
  results = Vector{Any}(nothing, length(files))
  # the most expensive rules have the most points, distribute them evenly
  Threads.@threads :dynamic for i in eachindex(files)
    results[i] = convert_rule(files[i])
  end
  results = filter(!isnothing, results)
  @assert allunique(r.new_path for r in results)

  println("$(length(results)) files to convert, $(length(removed)) to remove")
  foreach(f -> println("  remove ", f, ": ", REMOVED[f]), removed)
  source(r) = first(split(r.new_path, '/'))
  print_counts("Status", ["$(source(r)): $(r.record.status)" for r in results])
  print_counts("Changed quality", ["$(source(r)): $(r.old_quality) -> $(r.record.quality)" for r in results if r.old_quality != r.record.quality])
  print_counts("Digits", [lpad(r.record.digits, 3) for r in results])
  print_counts("Notes", [something(r.record.note, "-") for r in results])
  for r in results
    println(r.path, " -> ", r.new_path, "  ", r.record.status, " ", r.record.quality, " ", r.record.accuracy)
  end
  dry_run && return

  foreach(f -> rm(joinpath(ROOT, f)), removed)
  foreach(r -> rm(joinpath(ROOT, r.path)), results)
  for r in results
    file = joinpath(ROOT, r.new_path)
    mkpath(dirname(file))
    write(file, r.text)
  end
  for (dir, _, _) in walkdir(ROOT; topdown=false)
    isempty(readdir(dir)) && rm(dir)
  end

  by_path = Dict(r.path => r for r in results)
  lines = readlines(GOLDEN)
  header = findfirst(startswith("path\t"), lines)
  rows = map(lines[header+1:end]) do line
    columns = split(line, '\t')
    columns[1] in removed && return nothing
    haskey(by_path, columns[1]) && (columns[1] = by_path[columns[1]].new_path)
    return join(columns, '\t')
  end
  rows = sort(filter(!isnothing, rows); by = row -> first(split(row, '\t')))
  write(GOLDEN, join([lines[1:header]; rows], "\n") * "\n")
end

if abspath(PROGRAM_FILE) == @__FILE__
  main(ARGS)
end
