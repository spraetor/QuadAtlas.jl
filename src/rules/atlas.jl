# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Search in directories with rule files. The properties of the rules are read from an index file, so the coefficients
# are only read for the rules that are used.

using CRC32c: crc32c

"""
    RuleInfo

The properties of a rule in a [`RuleAtlas`](@ref), without its points and weights. Use `readRule(info)` to read these.

- `id`: the identifier, the path of the file without the extension, for example `"WV15/triangle/5-7"`
- `file`: the path of the file
- `domain`, `degree`
- `npoints`, `norbits`: the number of points and of symmetry orbits. `norbits` is `missing` if the file contains all points
- `quality`: for example `:PI`, see [`getQuality`](@ref)
- `symmetric`: whether the rule is fully symmetric, see [`isFullySymmetric`](@ref). It is `missing` on prisms and pyramids
- `margin`: the distance of the points to the boundary, see [`boundaryMargin`](@ref). It is 0 if it is not larger than
  [`boundaryTolerance`](@ref)
- `amplification`: the sum of the absolute values of the weights, divided by the absolute value of their sum. It is 1 if all weights are positive
- `accuracy`: the error of the rule, see [`quadratureAccuracy`](@ref), or `nothing` if it is not in the file
- `digits`: the number of digits in the file
- `status`: `:published`, `:refined`, `:corrected` or `:broken`
- `family`: a list of names
- `reference`: the source of the numbers, a key of `references.bib`
- `original`: the first publications of the rule, empty if only `reference` is known
- `year`: the year of the oldest of these publications, or `nothing`

`margin` and `amplification` are rounded to four digits. The functions [`isPositive`](@ref), [`isInside`](@ref) and [`isPI`](@ref) can be used as well.
"""
struct RuleInfo
  id::String
  file::String
  domain::AbstractDomain
  degree::Int
  npoints::Int
  norbits::Union{Int,Missing}
  quality::Symbol
  symmetric::Union{Bool,Missing}
  margin::Float64
  amplification::Float64
  accuracy::Union{Float64,Nothing}
  digits::Int
  status::Symbol
  family::Vector{String}
  reference::String
  original::Vector{String}
  year::Union{Int,Nothing}
end

isPositive(info::RuleInfo) = startswith(String(info.quality), "P")
isInside(info::RuleInfo) = endswith(String(info.quality), "I")
isPI(info::RuleInfo) = info.quality === :PI
domain(info::RuleInfo) = info.domain
domaintype(info::RuleInfo) = typeof(info.domain)
dimension(info::RuleInfo) = dimension(info.domain)
degree(info::RuleInfo) = info.degree
npoints(info::RuleInfo) = info.npoints
norbits(info::RuleInfo) = info.norbits

Base.:(==)(a::RuleInfo, b::RuleInfo) = all(isequal(getfield(a, name), getfield(b, name)) for name in fieldnames(RuleInfo))
Base.hash(info::RuleInfo, h::UInt) = hash(info.id, hash(info.file, h))

function Base.show(io::IO, info::RuleInfo)
  symmetry = ismissing(info.symmetric) ? "" : info.symmetric ? ", symmetric" : ", asymmetric"
  broken = info.status === :broken ? ", broken" : ""
  print(io, "RuleInfo(", info.id, ": ", Symbol(info.domain), ", degree ", info.degree, ", ", info.npoints, info.npoints == 1 ? " point, " : " points, ", info.quality, symmetry, broken, ")")
end


# ---- properties of a rule

# Kinds of orbits that are mapped to themselves by all symmetries of the domain. If a rule has only such orbits, it is fully
# symmetric, and there is no need to compare its points.
const _SYMMETRIC_KINDS = Dict{OrbitKind,Bool}()
const _SYMMETRIC_KINDS_LOCK = ReentrantLock()
_is_symmetric_kind(kind::OrbitKind) = lock(_SYMMETRIC_KINDS_LOCK) do
  get!(_SYMMETRIC_KINDS, kind) do
    # parameters without any relation
    params = [0.1234567, 0.2718281, 0.3141592][1:nparams(kind)]
    rule = CompactQuadratureRule(domaintype(kind)(), 0, [OrbitBlock(Float64, kind, params, 1.0)])
    isFullySymmetric(expand(rule)) === true
  end
end

function _is_symmetric(rule::CompactQuadratureRule, qr::QuadratureRule)
  domain(qr) isa Union{Prism,Pyramid} && return missing
  return all(block -> _is_symmetric_kind(block.kind), eachorbit(rule)) || isFullySymmetric(qr)
end
_is_symmetric(::QuadratureRule, qr::QuadratureRule) = something(isFullySymmetric(qr), missing)

_four_digits(x::Real) = round(Float64(x); sigdigits=4)

# The credits and the years of publications that are needed for the field `original` and `year`
struct Publications
  credits::CreditTable
  years::Dict{String,Union{Int,Nothing}}
end

Publications(credit_files::AbstractVector{<:AbstractString}) =
  Publications(_credit_table(credit_files), _publication_years(normpath(joinpath(@__DIR__, "..", "..", "references.bib"))))

# Compute all properties from the file
function _compute_info(id::AbstractString, file::AbstractString, publications::Publications)
  record, rule = readRule(BigFloat, file)
  rule isa CompactQuadratureRule && !hasWeights(rule) && throw(ArgumentError("The rule $file has no weights."))
  qr = rule isa CompactQuadratureRule ? expand(rule) : rule
  margin = boundaryMargin(qr)
  original = _first_publications(RuleEntry(id, record, domain(qr), qr.degree, qr.points, qr.weights), publications.credits)
  years = filter(!isnothing, [get(publications.years, key, nothing) for key in [original; record.reference]])
  return RuleInfo(id, file, domain(qr), qr.degree, length(qr), rule isa CompactQuadratureRule ? length(eachorbit(rule)) : missing,
    Symbol(record.quality), _is_symmetric(rule, qr), abs(margin) <= RULE_BOUNDARY_TOLERANCE ? 0.0 : _four_digits(margin),
    _four_digits(sum(abs, qr.weights) / abs(sum(qr.weights))), record.accuracy, record.digits, Symbol(record.status), record.family,
    record.reference, original, isempty(years) ? nothing : minimum(years))
end


# ---- index file

# The index of the rule files in the directory `compact` is the file `index.tsv` next to it. The columns are the fields of `RuleInfo`, and
# a checksum of the rule file. An entry is only used if the file still has this checksum.
const INDEX_COLUMNS = ("id", "checksum", "domain", "degree", "npoints", "norbits", "quality", "symmetric", "margin", "amplification",
  "accuracy", "digits", "status", "family", "reference", "original", "year")

_index_file(dir::AbstractString) = joinpath(dirname(abspath(joinpath(dir, ""))), "..", "index.tsv") |> normpath

# The checksum does not depend on the line ends, which git can change
_checksum(file::AbstractString) = string(crc32c(replace(read(file, String), "\r\n" => "\n")); base=16, pad=8)

_index_text(x) = string(x)
_index_text(::Union{Nothing,Missing}) = ""
_index_text(x::AbstractVector) = join(x, ",")
_index_text(x::AbstractDomain) = string(Symbol(x))

function _index_line(info::RuleInfo)
  return join((name == "checksum" ? _checksum(info.file) : _index_text(getfield(info, Symbol(name))) for name in INDEX_COLUMNS), "\t")
end

_domain_by_name(name) = (i = findfirst(Ω -> string(Symbol(Ω)) == name, Base.uniontypes(AllDomains)); isnothing(i) ? nothing : Base.uniontypes(AllDomains)[i]())

# The lines of an index file as a dictionary from the identifier to the texts of the other columns. Empty if there is no file, or if it has other columns
function _read_index(file::AbstractString)
  entries = Dict{String,Vector{SubString{String}}}()
  isfile(file) || return entries
  for (i, line) in enumerate(eachline(file))
    values = split(line, '\t')
    i == 1 && (values == collect(INDEX_COLUMNS) ? continue : return entries)
    length(values) == length(INDEX_COLUMNS) && (entries[values[1]] = values)
  end
  return entries
end

function _parse_info(values, file::AbstractString)
  column = Dict(zip(INDEX_COLUMNS, values))
  optional(T, name, empty) = isempty(column[name]) ? empty : parse(T, column[name])
  list(name) = String.(split(column[name], ","; keepempty=false))
  return RuleInfo(column["id"], file, _domain_by_name(column["domain"]), parse(Int, column["degree"]), parse(Int, column["npoints"]),
    optional(Int, "norbits", missing), Symbol(column["quality"]), optional(Bool, "symmetric", missing), parse(Float64, column["margin"]),
    parse(Float64, column["amplification"]), optional(Float64, "accuracy", nothing), parse(Int, column["digits"]), Symbol(column["status"]),
    list("family"), column["reference"], list("original"), optional(Int, "year", nothing))
end

# The identifiers and paths of all rule files in a directory, sorted
function _rule_files(dir::AbstractString)
  isdir(dir) || throw(ArgumentError("The directory $dir does not exist."))
  paths = [joinpath(root, name) for (root, _, names) in walkdir(dir) for name in names if endswith(name, ".yml")]
  return sort!([(join(splitpath(chopsuffix(relpath(path, dir), ".yml")), "/"), path) for path in paths])
end

# The files with the credits for the rules of a directory: those of the package, and the file next to the directory
function _credit_files(dirs)
  files = [_default_credits(); [joinpath(dirname(_index_file(dir)), "credits.yml") for dir in dirs]]
  return unique(filter(isfile, files))
end

function _write_index(dir::AbstractString; file::AbstractString=_index_file(dir))
  publications = Publications(_credit_files([dir]))
  lines = [_index_line(_compute_info(id, path, publications)) for (id, path) in _rule_files(dir)]
  write(file, join([join(INDEX_COLUMNS, "\t"); lines], "\n"), "\n")
  return nothing
end


# ---- atlas

"""
    RuleAtlas()
    RuleAtlas(dirs::AbstractString...)

The rules in one or more directories, by default in the database of this package. It is a collection of [`RuleInfo`](@ref), which
has the properties of a rule without its points and weights. Use [`findRules`](@ref) to search for rules and [`readRule`](@ref) to read
one of them.

`atlas[id]` is the rule with the identifier `id`, for example `"WV15/triangle/5-7"`. This is the path of the file in its
directory, without the extension.

The properties of the rules are read from the file `index.tsv` next to the directory. They are computed for files that are not in this
index or that have changed, which takes up to some seconds for 100 files. A file that cannot be read is an error.

# Example
```julia
atlas = RuleAtlas()
atlas["WV15/triangle/5-7"].margin   # 0.1013
count(isPI, atlas)
```
"""
struct RuleAtlas
  rules::Vector{RuleInfo}
  positions::Dict{String,Int}
end

function RuleAtlas(dir::AbstractString, dirs::AbstractString...)
  rules = RuleInfo[]
  publications = nothing   # only read if they are needed
  for d in (dir, dirs...)
    index = _read_index(_index_file(d))
    for (id, path) in _rule_files(d)
      entry = get(index, id, nothing)
      if !isnothing(entry) && entry[2] == _checksum(path)
        push!(rules, _parse_info(entry, path))
      else
        isnothing(publications) && (publications = Publications(_credit_files((dir, dirs...))))
        push!(rules, _compute_info(id, path, publications))
      end
    end
  end
  positions = Dict{String,Int}()
  for (i, info) in enumerate(rules)
    haskey(positions, info.id) && throw(ArgumentError("Two files have the identifier $(info.id): $(rules[positions[info.id]].file) and $(info.file)."))
    positions[info.id] = i
  end
  return RuleAtlas(rules, positions)
end

RuleAtlas() = RuleAtlas(normpath(joinpath(@__DIR__, "..", "..", "rules", "compact")))

Base.length(atlas::RuleAtlas) = length(atlas.rules)
Base.iterate(atlas::RuleAtlas, state...) = iterate(atlas.rules, state...)
Base.eltype(::Type{RuleAtlas}) = RuleInfo
Base.haskey(atlas::RuleAtlas, id::AbstractString) = haskey(atlas.positions, id)
Base.keys(atlas::RuleAtlas) = [info.id for info in atlas.rules]
Base.show(io::IO, atlas::RuleAtlas) = print(io, "RuleAtlas with ", length(atlas), " rules")

function Base.getindex(atlas::RuleAtlas, id::AbstractString)
  i = get(atlas.positions, id, nothing)
  isnothing(i) && throw(KeyError(id))
  return atlas.rules[i]
end

"""
    readRule([T,] info::RuleInfo)
    readRule([T,] atlas::RuleAtlas, id::AbstractString)

Read a rule that was found in a [`RuleAtlas`](@ref), or the rule with the identifier `id`.

# Example
```julia
record, rule = readRule(RuleAtlas(), "WV15/triangle/5-7")
```
"""
readRule(::Type{T}, info::RuleInfo) where {T<:Real} = readRule(T, info.file)
readRule(::Type{T}, atlas::RuleAtlas, id::AbstractString) where {T<:Real} = readRule(T, atlas[id])
readRule(atlas::RuleAtlas, id::AbstractString) = readRule(Float64, atlas, id)


# ---- search

_one_or_more(x::Union{AbstractString,Symbol,Integer,AbstractDomain}) = (x,)
_one_or_more(x) = x

function _check_names(name, values, allowed)
  for value in values
    Symbol(value) in allowed || throw(ArgumentError("$name=$(repr(value)) is not known. Use :any or one of $(join(repr.(allowed), ", "))."))
  end
  return Symbol.(collect(values))
end

_domain_symbol(Ω::AbstractDomain) = Symbol(Ω)
_domain_symbol(Ω::Union{Symbol,AbstractString}) = Symbol(Ω)

# The values for sorting, smaller is better. An unknown value is the worst.
_sort_value(info::RuleInfo, name::Symbol) =
  name === :inside ? !isInside(info) :
  name === :positive ? !isPositive(info) :
  name === :symmetric ? info.symmetric !== true :
  name in (:margin, :digits) ? -getfield(info, name) :
  name in (:degree, :npoints, :amplification, :id) ? getfield(info, name) :
  # whether the numbers are from the first publication itself
  name === :first_source ? !(isempty(info.original) || info.reference in info.original) :
  name in (:norbits, :accuracy, :year) ? (x = getfield(info, name); x isa Real ? Float64(x) : Inf) :
  throw(ArgumentError("The rules cannot be sorted by $(repr(name))."))

_sort_key(by::Symbol) = info -> (_sort_value(info, by),)
_sort_key(by::Union{Tuple,AbstractVector}) = info -> Tuple(_sort_value(info, name) for name in by)
_sort_key(by) = info -> (by(info),)

# The order of the rules if nothing else is given. A symmetric rule comes before all others of the same degree with `:prefer`, and only before those with the same
# number of points and the same quality otherwise.
_default_order(symmetric) = symmetric === :prefer ? (:degree, :symmetric, :npoints, :inside, :positive, :year, :first_source, :id) :
  (:degree, :npoints, :inside, :positive, :symmetric, :year, :first_source, :id)

"""
    findRules(atlas::RuleAtlas; criteria...)
    findRules(atlas::RuleAtlas, domain; criteria...)

All rules with the given properties, as a sorted vector of [`RuleInfo`](@ref). It is empty if there is no such rule. Without criteria,
these are all rules that are not broken.

# Criteria
- `domain`: for example `Triangle()` or `:triangle`
- `degree`: a number for exactly this degree, or several ones, for example `5:10`
- `reference`: the key of the source in `references.bib`, for example `"WV15"`
- `quality`: for example `:PI` or `(:PI, :PB)`, see [`getQuality`](@ref)
- `positive`: `true` for rules with positive weights, `false` for the others
- `points`: `:inside` for rules with all points strictly inside the domain, `:closed` if points on the boundary are allowed, too
- `symmetric`: `true` for rules that are fully symmetric, see [`isFullySymmetric`](@ref). This is not known for prisms and
  pyramids: it is an error for these domains, and without a `domain` they are not in the result. The values `:prefer` (default)
  and `:any` only change the order
- `max_points`, `min_digits`: limits for the number of points and of digits
- `status`: for example `:refined`. By default all but `:broken`, use `:any` for all
- `filter`: a function of the `RuleInfo` for all other conditions

Each of `domain`, `degree`, `reference`, `quality` and `status` can be a single value or several ones. The value `:any` is no condition.

# Order
The rules are sorted by degree. For each degree, symmetric rules are first, then those with fewer points, inside the domain, with positive weights, from the
oldest publication, with the numbers of this publication itself, and last by identifier. With `symmetric=:any`, the symmetry is only considered before the publication.

With `by`, other properties are compared first: a name or several ones, such as `(:npoints, :accuracy)`, or a function of the
`RuleInfo`, whose smallest value is first. The names are `:degree`, `:npoints`, `:norbits`, `:accuracy`, `:amplification`, `:year` (smallest first),
`:margin`, `:digits` (largest first), `:inside`, `:positive`, `:symmetric` (rules with this property first) and `:id`.

# Example
```julia
atlas = RuleAtlas()
findRules(atlas, Triangle(); degree=5:8, quality=:PI)
findRules(atlas; reference="WV15", degree=5)
findRules(atlas, Tetrahedron(); filter=info -> info.margin > 0.05, by=:npoints)
```
"""
function findRules(atlas::RuleAtlas; domain=:any, degree=:any, reference=:any, quality=:any, positive=:any, points=:any, symmetric=:prefer,
                   max_points=:any, min_digits=:any, status=nothing, filter=info -> true, by=())
  domains = domain === :any ? :any : _check_names("domain", map(_domain_symbol, _one_or_more(domain)), Symbol.(Base.uniontypes(AllDomains)))
  qualities = quality === :any ? :any : _check_names("quality", _one_or_more(quality), Symbol.(RULE_QUALITIES))
  states = status === :any ? :any : isnothing(status) ? Base.filter(!=(:broken), Symbol.(RULE_STATUS)) :
    _check_names("status", _one_or_more(status), Symbol.(RULE_STATUS))
  degrees = degree === :any ? :any : _one_or_more(degree)
  references = reference === :any ? :any : string.(collect(_one_or_more(reference)))
  positive in (:any, true, false) || throw(ArgumentError("positive must be true, false or :any."))
  points in (:any, :inside, :closed) || throw(ArgumentError("points must be :inside, :closed or :any."))
  symmetric in (:any, :prefer, true) || throw(ArgumentError("symmetric must be true, :prefer or :any."))
  if symmetric === true && domains !== :any
    unknown = intersect(domains, (:prism, :pyramid))
    isempty(unknown) || throw(ArgumentError("The symmetry of rules is not known for the domain $(first(unknown))."))
  end

  matches(value, allowed) = allowed === :any || value in allowed
  found = Base.filter(atlas.rules) do info
    matches(Symbol(info.domain), domains) && matches(info.degree, degrees) && matches(info.reference, references) &&
      matches(info.quality, qualities) && matches(info.status, states) &&
      (positive === :any || isPositive(info) == positive) &&
      (points === :any || isInside(info) || (points === :closed && endswith(String(info.quality), "B"))) &&
      (symmetric !== true || info.symmetric === true) &&
      (max_points === :any || info.npoints <= max_points) && (min_digits === :any || info.digits >= min_digits) && filter(info)
  end
  first_key, default_key = _sort_key(by), _sort_key(_default_order(symmetric))
  return sort!(found; by=info -> (first_key(info)..., default_key(info)...))
end

findRules(atlas::RuleAtlas, domain; criteria...) = findRules(atlas; domain, criteria...)

# The best of the rules, which all have at least the requested degree. See `findRule`
function _best_rule(rules::AbstractVector{RuleInfo}, degree::Integer, symmetric, by)
  candidates = filter(info -> info.degree >= degree, rules)
  if symmetric === :prefer
    symmetric_degrees = Set(info.degree for info in candidates if info.symmetric === true)
    only_symmetric = degree in symmetric_degrees
    filter!(info -> info.symmetric === true || !(only_symmetric || info.degree in symmetric_degrees), candidates)
  end
  isempty(candidates) && return nothing
  first_key, second_key = _sort_key(by), _sort_key((:inside, :positive, :symmetric, :year, :first_source, :id))
  return argmin(info -> (first_key(info)..., info.npoints, -info.degree, second_key(info)...), candidates)
end

function _check_selection(domain, criteria)
  Symbol(domain) === :any && throw(ArgumentError("A single domain is needed."))
  for name in (:degree, :domain)
    haskey(criteria, name) && throw(ArgumentError("The criterion `$name` is not possible here, it is given by the arguments."))
  end
end

const _SingleDomain = Union{AbstractDomain,Symbol,AbstractString}

"""
    findRule(atlas::RuleAtlas, domain, degree::Integer; criteria...)

The best rule on the domain that is exact at least for the given degree, as a [`RuleInfo`](@ref), or `nothing` if there is no such rule. The criteria are those
of [`findRules`](@ref). Without them, the weights can be negative and the points outside of the domain. Use `quality=:PI` for finite elements.

The best rule is the one with the fewest points. It can have a higher degree than requested, see `info.degree`. If several rules have the same number of
points, the one with the highest degree is used, and then the order is the one of `findRules`. With `by`, other properties are compared first. For example,
`by=:degree` gives the rule of the lowest possible degree.

# Symmetry
- `symmetric=:prefer` (default): if there is a symmetric rule of the requested degree, the result is symmetric, also if an asymmetric rule has fewer points. If there
  is none, the rule with the fewest points is used. An asymmetric rule is never used if there is a symmetric one of the same degree.
- `symmetric=true`: the result is always symmetric, if necessary with a higher degree and more points
- `symmetric=:any`: the rule with the fewest points

# Example
```julia
atlas = RuleAtlas()
findRule(atlas, Triangle(), 12; quality=:PI)
findRule(atlas, Quadrilateral(), 10; quality=:PI)                   # 22 points, asymmetric
findRule(atlas, Quadrilateral(), 10; quality=:PI, symmetric=true)   # 28 points, degree 11
```
"""
function findRule(atlas::RuleAtlas, domain::_SingleDomain, degree::Integer; symmetric=:prefer, by=(), criteria...)
  _check_selection(domain, criteria)
  return _best_rule(findRules(atlas, domain; symmetric, criteria...), degree, symmetric, by)
end

"""
    selectRules(atlas::RuleAtlas, domain; degrees, criteria...)

The best rule for each of the degrees, as a vector of pairs `degree => info`. Each rule is the result of [`findRule`](@ref) with the same criteria, so it
can have a higher degree, and the same rule can be there for several degrees. Degrees without a rule are left out. By default, `degrees` are all from 1 to the highest
degree of a rule with these properties.

The result can be changed or combined with that for other domains, and is the input of [`generate`](@ref).

# Example
```julia
atlas = RuleAtlas()
rules = selectRules(atlas, Triangle(); degrees=1:20, quality=:PI, symmetric=true)
for (degree, info) in rules
  println(degree, ": ", info)
end
```
"""
function selectRules(atlas::RuleAtlas, domain::_SingleDomain; degrees=nothing, symmetric=:prefer, by=(), criteria...)
  _check_selection(domain, criteria)
  rules = findRules(atlas, domain; symmetric, criteria...)
  degrees = something(degrees, 1:maximum(info -> info.degree, rules; init=0))
  selected = [Int(degree) => _best_rule(rules, degree, symmetric, by) for degree in degrees]
  return Pair{Int,RuleInfo}[degree => info for (degree, info) in selected if !isnothing(info)]
end
