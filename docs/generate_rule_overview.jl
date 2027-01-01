# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Base: Filesystem
using Printf: @sprintf
using QuadAtlas: RuleEntry, _credit_table, _default_credits, _entry_id, _first_publications, _group_rules, _publication_years

_domain_symbol(::Type{D}) where {D} = Symbol(D)
_domain_name(::Type{D}) where {D} = uppercasefirst(string(Symbol(D)))
_domain_filename(::Type{D}) where {D} = lowercase(string(Symbol(D))) * ".md"

_markdown_escape(s::AbstractString) = replace(s, "|" => "\\|", "\n" => " ")
_markdown_escape(x) = _markdown_escape(string(x))

_format_accuracy(x) = iszero(x) ? "0" : @sprintf("%.1e", Float64(x))

function _format_rule_reference(reference::AbstractString)
  key = _markdown_escape(reference)
  return "[$key](@cite)"
end

# A publication that contains the rule, with the status of our file
function _format_source(record::RuleRecord)
  note = isnothing(record.note) ? record.status : startswith(record.note, record.status) ? record.note : "$(record.status), $(record.note)"
  return "$(_format_rule_reference(record.reference)) ($(_markdown_escape(note)))"
end

_format_number(x) = @sprintf("%.1e", x)
# A point with this distance to the boundary is on the boundary, see the format of the rule files.
_format_margin(x) = abs(x) <= 1e-12 ? "0" : _format_number(x)
_format_symmetry(x) = isnothing(x) ? "–" : x <= 1e-10 ? "yes" : "no"

# The number of orbits of each kind, for example "1 s3, 2 s21"
function _format_orbits(rule::CompactQuadratureRule)
  counts = [kind => count(block -> block.kind === kind, eachorbit(rule)) for kind in orbitCatalog(rule.domain)]
  return join(("$n $(orbitName(kind))" for (kind, n) in counts if n > 0), ", ")
end

function _overview_header(io::IO, title::AbstractString)
  println(io, "# $(title)")
  println(io)
  println(io, "Quality markers:")
  println(io, "- `P`: positive weights")
  println(io, "- `N`: some negative weights")
  println(io, "- `I`: all quadrature points are strictly inside the reference element")
  println(io, "- `B`: some quadrature points lie on the boundary")
  println(io, "- `O`: some quadrature points lie outside the reference element")
end

function _write_domain_page(
  out_file::AbstractString,
  domain_name::AbstractString,
  domain_entries::AbstractVector;
)
  open(out_file, "w") do io
    _overview_header(io, "$(domain_name) Rules")
    println(io)
    println(io, "[Back to Database Overview](index.md)")

    if isempty(domain_entries)
      println(io)
      println(io, "_No rules found for this domain._")
      return
    end

    println(io)
    println(io, "Each row is one rule. Files with the same points and weights, up to a symmetry of the domain, are the same rule.")
    println(io, "*First publication* is the oldest publication with this rule that we know, see")
    println(io, "[Credits](../format.md#Credits). *Found in* lists the publications in the database that contain the rule, with the")
    println(io, "[status](../format.md#Status) of the file.")
    println(io)
    println(io, "The column *Accuracy* contains the error of the rule, see [File format](../format.md#Verification). If there are")
    println(io, "several files, it is the smallest one.")
    println(io, "*Weights* are the smallest and the largest weight, divided by the volume of the domain. *Margin* is")
    println(io, "the distance of the points to the boundary, see [`boundaryMargin`](@ref), and *E* the")
    println(io, "[`efficiency`](@ref). *Symmetric* tells whether the rule is fully symmetric, see")
    println(io, "[`isFullySymmetric`](@ref).")
    println(io, "The column *Orbits* contains the number of orbits of each kind, see")
    println(io, "[symmetry orbits](../orbits.md#$(domain_name)).")
    println(io)
    println(io, "| Degree | Points | Accuracy | Quality | Weights | Margin | E | Symmetric | Family | Orbits | First publication | Found in |")
    println(io, "| ---: | ---: | ---: | :---: | :---: | ---: | ---: | :---: | :--- | :--- | :--- | :--- |")
    for entry in domain_entries
      println(
        io,
        "| $(entry.degree) | $(entry.points) | `",
        _markdown_escape(entry.accuracy),
        "` | $(entry.quality) | $(entry.weights) | $(entry.margin) | $(entry.efficiency) | $(entry.symmetric) | $(join(entry.family, ", ")) | ",
        _markdown_escape(entry.orbits),
        " | ",
        join(map(_format_rule_reference, entry.first), ", "),
        " | ",
        join(map(_format_source, entry.records), ", "),
        " |",
      )
    end
  end
end

# The row of the overview for a group of files with the same rule
function _overview_entry(group, credits, year)
  group = sort(group; by = entry -> (year(entry.record.reference), entry.id))
  first_publication = _first_publications(group[1], credits)
  # the properties are computed from the most accurate file
  accuracy, i = findmin(entry -> entry.record.accuracy, group)
  rule = group[i].rule
  values = diagnostics(expand(rule))
  return (
    degree = maximum(entry -> entry.rule.degree, group),
    points = length(group[1].points),
    accuracy = _format_accuracy(accuracy),
    quality = group[i].record.quality,
    weights = "$(_format_number(values.min_weight)) … $(_format_number(values.max_weight))",
    margin = _format_margin(values.margin),
    efficiency = @sprintf("%.2f", values.efficiency),
    symmetric = _format_symmetry(values.symmetry),
    family = unique(name for entry in group for name in entry.record.family),
    orbits = _format_orbits(rule),
    first = isempty(first_publication) ? [group[1].record.reference] : first_publication,
    records = [entry.record for entry in group],
    id = group[1].id,
  )
end

"""
    generate_rule_overview(in_dir, out_dir::AbstractString; credits, bib)

Generate a split Markdown overview of the compact quadrature-rule database, producing
one page per domain and an index page below `out_dir`. `in_dir` is a directory or a list of directories.

There is one row for each different rule, with its first publication and all publications that contain it. The first
publications are read from the files `credits`, by default `rules/credits.yml`. For a rule without a credit, it is the oldest source in
the database. The years of the publications are read from the BibTeX file `bib`.
"""
function generate_rule_overview(
  in_dir::Union{AbstractString,AbstractVector{<:AbstractString}},
  out_dir::AbstractString;
  credits::AbstractVector{<:AbstractString} = _default_credits(),
  bib::AbstractString = joinpath(@__DIR__, "..", "references.bib"),
)
  Filesystem.mkpath(out_dir)
  credit_table = _credit_table(credits)
  years = Filesystem.isfile(bib) ? _publication_years(bib) : Dict{String,Union{Int,Nothing}}()
  year(key) = something(get(years, key, nothing), typemax(Int))

  files = RuleEntry[]
  for dir in (in_dir isa AbstractString ? [in_dir] : in_dir), (root, _, names) in Filesystem.walkdir(dir)
    for name in sort!(filter(endswith(".yml"), names))
      path = joinpath(root, name)
      println("Parsing '$(path)'")
      push!(files, RuleEntry(_entry_id(path), readRule(BigFloat, path)...))
    end
  end

  entries = Dict{Symbol, Vector{NamedTuple}}()
  file_counts = Dict{Symbol, Int}()
  for Domain in Base.uniontypes(QuadAtlas.AllDomains)
    D = _domain_symbol(Domain)
    of_domain = filter(entry -> entry.domain isa Domain, files)
    file_counts[D] = length(of_domain)
    groups, _ = _group_rules(of_domain)
    entries[D] = sort!(NamedTuple[_overview_entry(group, credit_table, year) for group in groups];
      by = entry -> (entry.degree, entry.points, entry.quality, entry.orbits, year(entry.first[1]), entry.id))
  end

  generated = String[]
  for Domain in Base.uniontypes(QuadAtlas.AllDomains)
    D = _domain_symbol(Domain)
    out_file = joinpath(out_dir, _domain_filename(Domain))
    _write_domain_page(out_file, _domain_name(Domain), entries[D])
    push!(generated, out_file)
  end

  index_file = joinpath(out_dir, "index.md")
  open(index_file, "w") do io
    _overview_header(io, "Quadrature Rule Database")
    println(io)
    println(io, "Per-domain rule overviews:")
    println(io)
    for Domain in Base.uniontypes(QuadAtlas.AllDomains)
      D = _domain_symbol(Domain)
      count = length(entries[D])
      filename = _domain_filename(Domain)
      print(io, "- [", _domain_name(Domain), "](", filename, "): ", count, " rule", count == 1 ? "" : "s")
      println(io, file_counts[D] > count ? " in $(file_counts[D]) files" : "")
    end
  end
  push!(generated, index_file)

  generated
end
