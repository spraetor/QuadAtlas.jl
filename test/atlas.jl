# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

module AtlasTests
using QuadAtlas
using QuadAtlas: INDEX_COLUMNS, Publications, _checksum, _compute_info, _credit_files, _index_file, _read_index, _rule_files, _write_index
using Test
include(joinpath(@__DIR__, "..", "rules", "roots.jl"))

const COMPACT = first(rule_roots())
const ATLAS = RuleAtlas()
ids(infos) = [info.id for info in infos]

# The index has all files with their current content. The values are compared by `rules/index.jl --check` in the workflow
@testset "Index files" for root in rule_roots()
  index = _read_index(_index_file(root))
  files = _rule_files(root)
  outdated = [id for (id, path) in files if !haskey(index, id) || index[id][2] != _checksum(path)]
  isempty(outdated) || @info "Run `julia --project=rules rules/index.jl`, the index is not up to date" outdated
  @test isempty(outdated)
  @test issubset(keys(index), first.(files))
end

@testset "Rules of an atlas" begin
  @test length(ATLAS) == length(_rule_files(COMPACT)) == length(collect(ATLAS))
  @test all(info -> info.file == joinpath(normpath(COMPACT), split(info.id, "/")...) * ".yml", ATLAS)
  info = ATLAS["WV15/triangle/5-7"]
  record, rule = readRule(ATLAS, info.id)
  qr = expand(rule)
  @test (info.domain, info.degree, info.npoints, info.norbits) == (Triangle(), 5, 7, 3)
  @test info.quality === :PI && isPI(info) && isInside(info) && isPositive(info) && info.symmetric === true
  @test info.margin ≈ boundaryMargin(qr) rtol=1e-3
  @test info.amplification == 1
  @test (info.accuracy, info.digits, string(info.status), info.reference) == (record.accuracy, record.digits, record.status, record.reference)
  @test occursin("5-7: triangle, degree 5, 7 points, PI, symmetric", sprint(show, info))
  @test sprint(show, ATLAS) == "RuleAtlas with $(length(ATLAS)) rules" && eltype(ATLAS) == RuleInfo
  @test domain(info) == Triangle() && QuadAtlas.domaintype(info) == Triangle
  @test length(Set([info, RuleAtlas()[info.id]])) == 1   # equal infos have the same hash
  @test last(readRule(info)) isa CompactQuadratureRule{Triangle,Float64}
  @test last(readRule(BigFloat, info)) isa CompactQuadratureRule{Triangle,BigFloat}
  @test last(readRule(BigFloat, ATLAS, info.id)) isa CompactQuadratureRule{Triangle,BigFloat}
  @test haskey(ATLAS, info.id) && !haskey(ATLAS, "WV15/triangle/5-8") && info.id in keys(ATLAS)
  @test_throws KeyError ATLAS["WV15/triangle/5-8"]
  @test_throws KeyError readRule(ATLAS, "WV15/triangle/5-8")
  @test_throws ArgumentError RuleAtlas("does-not-exist")
  @test_throws "Two files have the identifier" RuleAtlas(COMPACT, COMPACT)
  # the credits are included
  @test ATLAS["TWB05/triangle/2-3"].original == ["Str71"] && ATLAS["TWB05/triangle/2-3"].year == 1971
  @test ismissing(first(findRules(ATLAS, Prism())).symmetric)
  # quality and number of points fit together
  @test all(info -> (info.amplification == 1) || !isPositive(info), ATLAS)
  @test all(info -> isInside(info) == (info.margin > 0), ATLAS)
end

# Computed values are the same as those of the index, also for other directories
@testset "Files without an index" begin
  mktempdir() do dir
    chosen = ["WV15/triangle/5-7", "Gun75/triangle/7-14", "LJ75/triangle/2-3", "WV15/prism/1-1", "WV15/line/1-1"]
    chosen = filter(id -> haskey(ATLAS, id), chosen)
    for id in chosen
      path = joinpath(dir, "my", split(id, "/")...) * ".yml"
      mkpath(dirname(path)); cp(ATLAS[id].file, path)
    end
    root = joinpath(dir, "my")
    same(a, b) = all(isequal(getfield(a, name), getfield(b, name)) for name in fieldnames(RuleInfo) if name != :file)
    computed = RuleAtlas(root)
    @test sort(chosen) == keys(computed) && all(same(computed[id], ATLAS[id]) for id in chosen)

    _write_index(root)
    @test isfile(joinpath(dir, "index.tsv")) && all(same(info, ATLAS[info.id]) for info in RuleAtlas(root * "/"))

    # the index is used if the checksum is right, and not if the file has changed
    index, file = joinpath(dir, "index.tsv"), RuleAtlas(root)["WV15/triangle/5-7"].file
    write(index, replace(read(index, String), "\tPI\t" => "\tNO\t"))
    @test RuleAtlas(root)["WV15/triangle/5-7"].quality === :NO
    write(file, replace(read(file, String), "\n" => "\r\n"))
    @test RuleAtlas(root)["WV15/triangle/5-7"].quality === :NO   # other line ends are not a change
    write(file, replace(read(file, String), "digits: 64" => "digits: 65"))
    @test RuleAtlas(root)["WV15/triangle/5-7"].quality === :PI && RuleAtlas(root)["WV15/triangle/5-7"].digits == 65
    write(index, "another\tformat\n")
    @test length(RuleAtlas(root)) == length(chosen) && RuleAtlas(root)["Gun75/triangle/7-14"].quality === :NO

    # a file with all points
    record, rule = readRule(BigFloat, ATLAS, "WV15/triangle/5-7")
    writeRule(joinpath(root, "points.yml"), RuleRecord(record, expand(rule)), expand(rule))
    info = RuleAtlas(root)["points"]
    @test ismissing(info.norbits) && info.npoints == 7 && info.symmetric === true && info.original == ATLAS["WV15/triangle/5-7"].original

    write(joinpath(root, "damaged.yml"), "schema: 2\n")
    @test_throws RuleFormatError RuleAtlas(root)
  end
end

@testset "Search" begin
  @test length(findRules(ATLAS)) == count(info -> info.status != :broken, ATLAS)
  @test length(findRules(ATLAS; status=:any)) == length(ATLAS)
  @test all(info -> info.status === :refined, findRules(ATLAS; status=:refined))
  found = findRules(ATLAS, Triangle(); degree=5:8, quality=:PI)
  @test !isempty(found) && all(info -> info.domain == Triangle() && info.degree in 5:8 && isPI(info), found)
  @test found == findRules(ATLAS; domain=:triangle, degree=[5, 6, 7, 8], quality=(:PI,))
  @test issorted(info.degree for info in found)
  @test "WV15/triangle/5-7" in ids(findRules(ATLAS; reference="WV15", degree=5))
  @test all(info -> info.reference == "WV15" && info.degree == 5, findRules(ATLAS; reference="WV15", degree=5))
  @test findRules(ATLAS; reference="nobody") == RuleInfo[]
  @test length(findRules(ATLAS; positive=true)) + length(findRules(ATLAS; positive=false)) == length(findRules(ATLAS))
  inside, closed = findRules(ATLAS; points=:inside), findRules(ATLAS; points=:closed)
  @test all(isInside, inside) && issubset(ids(inside), ids(closed)) && all(info -> info.margin >= 0, closed)
  @test all(info -> info.symmetric === true, findRules(ATLAS; symmetric=true))
  @test all(info -> info.npoints <= 10 && info.digits >= 60, findRules(ATLAS; max_points=10, min_digits=60))
  @test all(info -> info.margin > 0.05, findRules(ATLAS, Tetrahedron(); filter=info -> info.margin > 0.05))

  # the order: symmetric rules first within a degree, or only for equal rules
  @test first(findRules(ATLAS, Triangle(); degree=30, quality=:PI)).symmetric === true
  @test first(findRules(ATLAS, Triangle(); degree=30, quality=:PI, symmetric=:any)).npoints == 168
  @test issorted(info.npoints for info in findRules(ATLAS, Triangle(); by=:npoints))
  @test issorted(-info.margin for info in findRules(ATLAS, Triangle(); by=(:margin, :npoints)))
  @test issorted(info.npoints / info.degree for info in findRules(ATLAS, Triangle(); by=info -> info.npoints / info.degree))

  @test_throws "domain" findRules(ATLAS, :triangel)
  @test_throws "quality" findRules(ATLAS; quality=:PX)
  @test_throws "status" findRules(ATLAS; status=:good)
  @test_throws "points" findRules(ATLAS; points=:outside)
  @test_throws "symmetric" findRules(ATLAS; symmetric=false)
  @test_throws "sorted by" findRules(ATLAS; by=:beauty)
  @test_throws "not known for the domain prism" findRules(ATLAS, Prism(); symmetric=true)
  @test !isempty(findRules(ATLAS, Prism()))
end

# the same definition as in the documentation of `findRule`, but not optimized
@testset "The best rule of a degree" begin
  for Ω in (Triangle(), Quadrilateral(), Hexahedron(), Prism()), quality in (:PI, :any), symmetric in (:prefer, true, :any)
    Ω == Prism() && symmetric === true && continue
    all_rules = findRules(ATLAS, Ω; quality, symmetric)
    highest = maximum(info.degree for info in all_rules)
    for degree in 1:highest+1
      info = findRule(ATLAS, Ω, degree; quality, symmetric)
      degree > highest && (@test isnothing(info); continue)
      possible = filter(other -> other.degree >= degree, all_rules)
      if symmetric === :prefer && any(other -> other.degree == degree && other.symmetric === true, possible)
        @test info.symmetric === true
        filter!(other -> other.symmetric === true, possible)
      elseif symmetric === :prefer
        filter!(other -> other.symmetric === true || !any(r -> r.degree == other.degree && r.symmetric === true, possible), possible)
      end
      @test info in possible && info.npoints == minimum(other.npoints for other in possible)
      @test info.degree == maximum(other.degree for other in possible if other.npoints == info.npoints)
    end
    @test selectRules(ATLAS, Ω; quality, symmetric) == [degree => findRule(ATLAS, Ω, degree; quality, symmetric) for degree in 1:highest]
  end

  # a symmetric rule of the degree is used even if it has more points, and a gap is filled depending on `symmetric`
  points(args...; kwargs...) = (info = findRule(ATLAS, args...; kwargs...); (info.degree, info.npoints, info.symmetric))
  @test points(Triangle(), 7; quality=:PI) == (7, 15, true) && points(Triangle(), 7; quality=:PI, symmetric=:any) == (7, 12, false)
  @test points(Quadrilateral(), 10; quality=:PI) == (10, 22, false) && points(Quadrilateral(), 10; quality=:PI, symmetric=true) == (11, 28, true)
  @test points(Hexahedron(), 4; quality=:PI) == (5, 14, true)
  @test findRule(ATLAS, :triangle, 5; quality=:PI) == findRule(ATLAS, Triangle(), 5; quality=:PI)

  # other orders
  @test findRule(ATLAS, Hexahedron(), 4; by=:degree, symmetric=:any).degree == minimum(info.degree for info in findRules(ATLAS, Hexahedron()) if info.degree >= 4)
  @test findRule(ATLAS, Triangle(), 5; by=:margin).margin == maximum(info.margin for info in findRules(ATLAS, Triangle(); symmetric=true) if info.degree >= 5)

  rules = selectRules(ATLAS, Triangle(); degrees=(3, 5, 1000), quality=:PI)
  @test first.(rules) == [3, 5] && rules isa Vector{Pair{Int,RuleInfo}}
  @test isempty(selectRules(ATLAS, Triangle(); reference="nobody"))
  @test isnothing(findRule(ATLAS, Triangle(), 5; max_points=1))
  @test_throws "`degree` is not possible" findRule(ATLAS, Triangle(), 5; degree=3)
  @test_throws "`degree` is not possible" selectRules(ATLAS, Triangle(); degree=3)
  @test_throws "not known for the domain prism" findRule(ATLAS, Prism(), 3; symmetric=true)
  @test_throws "domain" findRule(ATLAS, :any, 3)
end
end

@testset "The numbers of the first publication are preferred" begin
  # the same rule is in LJ75 and Dun85b, among others
  for degree in (8, 9)
    info = findRule(RuleAtlas(), Triangle(), degree; quality=:PI)
    @test info.reference == "LJ75" && isempty(setdiff(info.original, ["LJ75"]))
  end
end
