# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using Base: Filesystem
using Printf: @sprintf

_domain_symbol(::Type{D}) where {D} = Symbol(D)
_domain_name(::Type{D}) where {D} = uppercasefirst(string(Symbol(D)))
_domain_filename(::Type{D}) where {D} = lowercase(string(Symbol(D))) * ".md"

function _read_rule_file(path::AbstractString)
  record, rule = readRule(path)
  return record, rule, expand(rule)
end

_markdown_escape(s::AbstractString) = replace(s, "|" => "\\|", "\n" => " ")
_markdown_escape(x) = _markdown_escape(string(x))

_format_accuracy(x) = iszero(x) ? "0" : @sprintf("%.1e", Float64(x))

function _format_rule_reference(reference::AbstractString)
  key = _markdown_escape(reference)
  return "[$key](@cite)"
end

function _format_original(original::AbstractVector, reference::AbstractString)
  keys = [k for k in original if k != reference]
  isempty(keys) && return ""
  join((_format_rule_reference(k) for k in keys), ", ")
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
    println(io, "The column *Accuracy* contains the error of the rule, see [File format](../format.md#Verification).")
    println(io, "*Weights* are the smallest and the largest weight, divided by the volume of the domain. *Margin* is")
    println(io, "the distance of the points to the boundary, see [`boundaryMargin`](@ref), and *E* the")
    println(io, "[`efficiency`](@ref). *Symmetric* tells whether the rule is fully symmetric, see")
    println(io, "[`isFullySymmetric`](@ref).")
    println(io, "The column *Orbits* contains the number of orbits of each kind, see")
    println(io, "[symmetry orbits](../orbits.md#$(domain_name)).")
    println(io)
    println(io, "| Degree | Points | Accuracy | Quality | Weights | Margin | E | Symmetric | Status | Family | Orbits | Original | Reference |")
    println(io, "| ---: | ---: | ---: | :---: | :---: | ---: | ---: | :---: | :--- | :--- | :--- | :--- | :--- |")
    for entry in domain_entries
      println(
        io,
        "| $(entry.degree) | $(entry.points) | `",
        _markdown_escape(entry.accuracy),
        "` | $(entry.quality) | $(entry.weights) | $(entry.margin) | $(entry.efficiency) | $(entry.symmetric) | $(entry.status) | $(join(entry.family, ", ")) | ",
        _markdown_escape(entry.orbits),
        " | ",
        _format_original(entry.original, entry.reference),
        " | ",
        _format_rule_reference(entry.reference),
        isnothing(entry.note) ? "" : " ($(_markdown_escape(entry.note)))",
        " |",
      )
    end
  end
end

"""
    generate_rule_overview(in_dir::AbstractString, out_dir::AbstractString)

Generate a split Markdown overview of the compact quadrature-rule database, producing
one page per domain and an index page below `out_dir`.
"""
function generate_rule_overview(in_dir::AbstractString, out_dir::AbstractString)
  Filesystem.mkpath(out_dir)

  entries = Dict{Symbol, Vector{NamedTuple}}()
  for Domain in Base.uniontypes(QuadAtlas.AllDomains)
    entries[_domain_symbol(Domain)] = NamedTuple[]
  end

  for (root, _, files) in Filesystem.walkdir(in_dir)
    for file in sort!(collect(f for f in files if endswith(f, ".yml")))
      path = joinpath(root, file)
      println("Parsing '$(path)'")
      record, rule, qr = _read_rule_file(path)
      D = Symbol(domaintype(qr))
      values = diagnostics(qr)
      push!(entries[D], (
        degree = qr.degree,
        points = length(qr),
        accuracy = _format_accuracy(something(record.accuracy, values.accuracy)),
        quality = record.quality,
        weights = "$(_format_number(values.min_weight)) … $(_format_number(values.max_weight))",
        margin = _format_margin(values.margin),
        efficiency = @sprintf("%.2f", values.efficiency),
        symmetric = _format_symmetry(values.symmetry),
        status = record.status,
        family = record.family,
        orbits = _format_orbits(rule),
        reference = record.reference,
        original = record.original,
        note = record.note,
        path = relpath(path, in_dir),
      ))
    end
  end

  for domain in keys(entries)
    sort!(entries[domain]; by = entry -> (entry.degree, entry.points, entry.accuracy, entry.quality, entry.orbits, entry.reference, entry.path))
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
      println(io, "- [", _domain_name(Domain), "](", filename, "): ", count, " rule", count == 1 ? "" : "s")
    end
  end
  push!(generated, index_file)

  generated
end
