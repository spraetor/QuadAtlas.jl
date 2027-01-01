# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Tests of the export extension (requires BibFormatter, BibInternal, BibParser, OteraEngine).
# Run with:
#   julia --project=test/export -e 'using Pkg; Pkg.instantiate(); include("test/export/runtests.jl")'
using QuadAtlas
using BibFormatter, BibInternal, BibParser, OteraEngine
using Test

const ROOT = joinpath(@__DIR__, "..", "..")
include(joinpath(ROOT, "test", "readme_blocks.jl"))
include(joinpath(ROOT, "test", "conical.jl"))

@testset "Export extension" begin
  @testset "generate DUNE headers" begin
    # A small input set covering rules with and without a credit
    mktempdir() do dir
      in_dir = joinpath(dir, "rules")
      mkpath(in_dir)
      for f in ("WV15/triangle/1-1.yml", "WV15/triangle/2-3.yml",
                "WV15/triangle/5-7.yml", "Gat88/triangle/7-12.yml", "WV15/tetrahedron/2-4.yml",
                "WV15/tetrahedron/3-8.yml", "WV15/hexahedron/3-6.yml", "WV15/quadrilateral/11-28.yml")
        target = joinpath(in_dir, replace(f, "/" => "_"))
        record, rule = readRule(BigFloat, joinpath(ROOT, "rules", "compact", f))
        writeRule(target, RuleRecord(record, rule), rule)
      end
      # the same rule from another source
      record, rule = readRule(BigFloat, joinpath(in_dir, "WV15_triangle_5-7.yml"))
      writeRule(joinpath(in_dir, "same_5-7.yml"), RuleRecord(rule; reference="Pap15", digits=record.digits), rule)
      # a rule whose degree is wrong must be detected and skipped
      text = read(joinpath(in_dir, "WV15_triangle_2-3.yml"), String)
      write(joinpath(in_dir, "wrong_3-3.yml"), replace(text, "degree: 2" => "degree: 3"))
      # a rule with the status "broken" is not even checked
      record, rule = readRule(BigFloat, joinpath(in_dir, "WV15_triangle_2-3.yml"))
      rule = CompactQuadratureRule(rule.domain, 3, eachorbit(rule))
      writeRule(joinpath(in_dir, "broken_3-3.yml"), RuleRecord(record, rule; status="broken", note="wrong degree"), rule)

      file = joinpath(in_dir, "WV15_tetrahedron_3-8.yml")
      record, rule = readRule(BigFloat, file)
      writeRule(file, RuleRecord(record, rule; original=["NoSuchKey99"]), rule)

      out_dir = joinpath(dir, "dune")
      res = generate(joinpath(ROOT, "ext", "dune.templ.hh"), in_dir, out_dir;
        refOut = duneReferenceElement, filter = isPI, precision = 34)

      @test length(res.failures) == 1
      @test endswith(res.failures[1][1], "wrong_3-3.yml")
      @test endswith(only(res.broken), "broken_3-3.yml")
      @test res.failures[1][2] == :expand_polynomials

      # the files are at another place, but the rule is the same: Rad48 for the 7-point rule
      tri = res.selected[:triangle]
      @test [e.id for e in tri[5].original] == ["Rad48"]
      @test ismissing(tri[3])  # no degree-3 rule in the input set (degree 3 entry was broken)

      text = read(joinpath(out_dir, "triangle.hh"), String)
      @test occursin("// Rule from: J. Radon", text)
      @test occursin("// Coefficients from:", text)
      @test occursin("// Source: K. Gatermann", text)   # the source is the first publication
      @test occursin("Rule from: A. H. Stroud", text)
      @test occursin("// Rule from: NoSuchKey99", read(joinpath(out_dir, "tetrahedron.hh"), String))
      for D in ("triangle", "tetrahedron", "hexahedron", "quadrilateral")
        @test isfile(joinpath(out_dir, D * ".hh"))
      end
    end
  end

  @testset "Overview with one row for each rule" begin
    mktempdir() do dir
      for f in ("WV15/triangle/5-7", "WX03/triangle/5-7", "WV15/triangle/14-42", "WV15/triangle/18-67", "WV15/pyramid/4-10")
        target = joinpath(dir, "rules", f * ".yml")
        mkpath(dirname(target))
        cp(joinpath(ROOT, "rules", "compact", f * ".yml"), target)
      end
      page(name) = filter(startswith(r"\| \d"), readlines(joinpath(dir, "out", name)))
      redirect_stdout(() -> generate_rule_overview(joinpath(dir, "rules"), joinpath(dir, "out")), devnull)
      rows = page("triangle.md")
      @test length(rows) == 3
      # the sources are sorted by their year
      @test occursin(r"\| \[Rad48\]\(@cite\) \| \[WX03\]\(@cite\) \(.*\), \[WV15\]\(@cite\) \(.*\) \|$", rows[1])
      @test occursin("| [Dun85b](@cite) | [WV15](@cite) (", rows[2])
      @test occursin("| [WV15](@cite) | [WV15](@cite) (", rows[3])   # no credit
      @test occursin("| [KYM13b](@cite) |", only(page("pyramid.md")))
      @test occursin("[Triangle](triangle.md): 3 rules in 4 files", read(joinpath(dir, "out", "index.md"), String))

      # without credits, the oldest source is used
      redirect_stdout(() -> generate_rule_overview([joinpath(dir, "rules")], joinpath(dir, "out"); credits=String[]), devnull)
      @test occursin("| [WX03](@cite) | [WX03](@cite) (", page("triangle.md")[1])
    end
  end

  @testset "prefer higher degree" begin
    mktempdir() do dir
      in_dir = joinpath(dir, "rules"); mkpath(in_dir)
      for f in ("WV15/tetrahedron/5-14.yml", "WV15/tetrahedron/3-8.yml")
        cp(joinpath(ROOT, "rules", "compact", f), joinpath(in_dir, replace(f, "/" => "_")))
      end
      # a rule of degree 4 with the same number of points as the one of degree 5
      record, rule = readRule(BigFloat, joinpath(in_dir, "WV15_tetrahedron_5-14.yml"))
      rule = CompactQuadratureRule(rule.domain, 4, eachorbit(rule))
      writeRule(joinpath(in_dir, "degree_4-14.yml"), RuleRecord(record, rule), rule)
      res = generate(joinpath(ROOT, "ext", "dune.templ.hh"), in_dir, joinpath(dir, "out");
        refOut = duneReferenceElement, filter = isPI, precision = 34)
      tet = res.selected[:tetrahedron]
      @test ismissing(tet[4])
      @test tet[5].qr.degree == 5
      @test tet[3].qr.degree == 3
      text = read(joinpath(dir, "out", "tetrahedron.hh"), String)
      # case 4 falls through to case 5
      @test occursin(r"case 4:\s*case 5:", text)

      res = generate(joinpath(ROOT, "ext", "dune.templ.hh"), in_dir, joinpath(dir, "out2");
        refOut = duneReferenceElement, filter = isPI, precision = 34, prefer_higher_degree = false)
      @test res.selected[:tetrahedron][4].qr.degree == 4
    end
  end

  # Copy rules of the database to a directory and return it
  function rule_dir(dir, files...)
    in_dir = mkpath(joinpath(dir, "rules"))
    foreach(f -> cp(joinpath(ROOT, "rules", "compact", f), joinpath(in_dir, replace(f, "/" => "_"))), files)
    return in_dir
  end
  quiet(f) = redirect_stdout(f, devnull)

  @testset "The rounded numbers are checked" begin
    template = joinpath(ROOT, "ext", "julia.templ.jl")
    mktempdir() do dir
      in_dir = rule_dir(dir, "WV15/triangle/5-7.yml")
      out_dir = mkpath(joinpath(dir, "out"))
      file = joinpath(out_dir, "triangle.jl")
      write(file, "old")
      run(; kwargs...) = quiet(() -> generate(template, in_dir, out_dir; filter=isPI, kwargs...))

      # with 2 digits, the sum of the weights is 1.98 instead of 2. Existing files are not changed.
      @test_throws r"5-7.yml: output_weights, error 1.00e-02, source WV15" run(precision=1, strict=true)
      @test readdir(out_dir) == ["triangle.jl"] && read(file, String) == "old"

      res = run(precision=1)
      failure = only(res.failures)
      @test failure.stage == :output_weights && failure.error ≈ 0.01 && failure.reference == "WV15"
      @test all(ismissing, res.selected[:triangle])
      @test !occursin("parse(T", read(file, String)) && !any(endswith(".tmp"), readdir(out_dir))

      # the limit depends on the target
      @test only(run(precision=6).failures).stage in (:output_weights, :output_polynomials)
      @test isempty(run(precision=6, tol=1e-5, strict=true).failures)
      @test isempty(run(precision=16, strict=true).failures)
      @test_throws ArgumentError run(precision=100)
    end

    # The filter must accept the rounded rule. If it does not, the next rule is used.
    mktempdir() do dir
      in_dir = rule_dir(dir, "WV15/triangle/5-7.yml", "WV15/triangle/6-12.yml")
      record, rule = readRule(BigFloat, joinpath(in_dir, "WV15_triangle_6-12.yml"))
      rule5 = CompactQuadratureRule(rule.domain, 5, eachorbit(rule))   # a second rule of degree 5
      writeRule(joinpath(in_dir, "second.yml"), RuleRecord(record, rule5), rule5)
      rounded(qr) = all(w -> parse(BigFloat, QuadAtlas._format_number(w, 21)) == w, qr.weights)
      res = quiet(() -> generate(template, in_dir, joinpath(dir, "out"); precision=20, prefer_higher_degree=false,
        filter = qr -> !(length(qr) == 7 && rounded(qr))))
      @test (only(res.failures).stage, only(res.failures).error) == (:output_filter, nothing)
      @test endswith(only(res.failures).path, "5-7.yml")
      @test length(res.selected[:triangle][5].qr) == 12
    end
  end

  @testset "Degree zero" begin
    mktempdir() do dir
      in_dir = rule_dir(dir, "WV15/quadrilateral/3-4.yml")
      rule = CompactQuadratureRule(Line(), 0, [OrbitBlock(orbitKind(Line(), :zero1), (), big(1.0))])
      file = joinpath(in_dir, "midpoint.yml")
      writeRule(file, RuleRecord(rule; reference="TEST", digits=5), rule)
      @test isempty(validateRule(file))
      run(; kwargs...) = quiet(() -> generate(joinpath(ROOT, "ext", "julia.templ.jl"), in_dir, joinpath(dir, "out"); kwargs...))
      failure = only(run().failures)
      @test failure.path == file && failure.stage == :degree_zero
      @test_throws r"midpoint.yml: degree_zero" run(strict=true)
    end
  end

  @testset "Highest degree" begin
    mktempdir() do dir
      in_dir = mkpath(joinpath(dir, "rules"))
      for domain in ("triangle", "tetrahedron"), name in ("2-" * (domain == "triangle" ? "3" : "4"), domain == "triangle" ? "4-6" : "5-14")
        cp(joinpath(ROOT, "rules", "compact", "WV15", domain, name * ".yml"), joinpath(in_dir, "$domain-$name.yml"))
      end
      res = quiet(() -> generate(joinpath(ROOT, "ext", "julia.templ.jl"), in_dir, joinpath(dir, "out"); highest_degree=Dict(:triangle => 3)))
      @test length(res.selected[:triangle]) == 2 && length(res.selected[:tetrahedron]) == 5
    end
  end

  # The license texts of the sources are in the files with their rules, and only there
  @testset "Notices of the sources" begin
    mktempdir() do dir
      in_dir = mkpath(joinpath(dir, "rules"))
      cp(joinpath(ROOT, "rules", "compact", "WV15", "triangle", "5-7.yml"), joinpath(in_dir, "a.yml"))
      cp(joinpath(ROOT, "rules", "compact", "LJ75", "triangle", "2-3.yml"), joinpath(in_dir, "b.yml"))
      cp(joinpath(ROOT, "rules", "compact", "WV15", "tetrahedron", "5-14.yml"), joinpath(in_dir, "c.yml"))
      notices = Dict("WV15" => "First line\n\nlast line\n", "WX03" => "not used")
      for (template, triangle) in ("dune.templ.hh" => "   *\n   * First line\n   *\n   * last line\n   ****", "julia.templ.jl" => "\n\n First line\n\n last line\n==#")
        quiet(() -> generate(joinpath(ROOT, "ext", template), in_dir, joinpath(dir, "out"); notices))
        text(domain) = read(joinpath(dir, "out", domain * last(splitext(template))), String)
        @test occursin(triangle, text("triangle")) && occursin("First line", text("tetrahedron"))
        @test !occursin("First line", text("hexahedron")) && !occursin("not used", text("triangle"))
      end
    end

    sources = QuadAtlas.load_file(joinpath(ROOT, "rules", "sources.yml"))
    for source in sources, domain in ("triangle", "tetrahedron", "pyramid"), file in ("dune/$domain.hh", "julia/$domain.jl")
      haskey(source, "notice") || continue
      text = read(joinpath(ROOT, "generated", file), String)
      name = Dict("WV15" => "P. E. Vincent. On", "WHZ26" => "D. W. Zingg. Very")[source["key"]]
      lines = filter(!isempty, split(source["notice"], '\n'))
      @test occursin(name, text) == all(line -> occursin(line, text), lines)
    end
  end

  # Load the file of each domain in its own module. The requested and the delivered degree can be different.
  @testset "Load the generated Julia files: $(nameof(Ω))" for Ω in Base.uniontypes(QuadAtlas.AllDomains)
    m = Module()
    Base.include(m, joinpath(ROOT, "generated", "julia", string(Symbol(Ω)) * ".jl"))
    name = string(nameof(Ω))
    constructor = Base.invokelatest(getglobal, m, Symbol(name, "QuadRule"))
    rule(args...) = Base.invokelatest(constructor, args...)
    text = read(joinpath(ROOT, "generated", "julia", string(Symbol(Ω)) * ".jl"), String)
    highest = maximum(parse(Int, m[1]) for m in eachmatch(r"::Val\{ (\d+) \}", text); init=-1)
    @test (highest == -1) == (Ω in (Point, Line))   # no rules in the database
    for degree in 0:highest, T in (degree in (0, highest) ? (Float32, Float64) : (Float64,))
      r = rule(T, degree)
      @test r.degree >= max(degree, 1) && length(r.points) == length(r.weights) && eltype(r.weights) == T
      T == Float64 || continue
      qr = QuadratureRule(Ω(), r.degree, r.points, r.weights)
      @test testWeights(qr; tol=1e-13) && testQuadratureRule(qr; tol=1e-12) && isPI(qr)
      # see SYMMETRIC_DOMAINS in generated/generate.jl
      Ω <: Union{Triangle,Tetrahedron,Quadrilateral,Hexahedron} && @test isFullySymmetric(qr)
    end
    highest >= 0 && @test rule(1).weights == rule(Val(1)).weights == rule(Float64, 0).weights
    @test_throws ArgumentError rule(highest + 1)
    @test_throws ArgumentError rule(-1)
  end

  # Compile the headers with replacements for the classes of DUNE, see dune/consumer.cc.
  @testset "Compile the generated DUNE headers" begin
    compiler = Sys.which(get(ENV, "CXX", "g++"))
    if isnothing(compiler)
      @info "No C++ compiler found, the DUNE headers are not compiled"
      @test_skip false
    else
      mktempdir() do dir
        source, binary = joinpath(@__DIR__, "dune"), joinpath(dir, "consumer")
        @test success(pipeline(`$compiler -std=c++17 -I $source -I $(joinpath(ROOT, "generated", "dune")) $(joinpath(source, "consumer.cc")) -o $binary`; stderr))
        @test success(pipeline(`$binary`; stderr))
      end
    end
  end

  # The examples that need the extension. The others are in test/readme_examples.jl.
  @testset "README example $i" for (i, code) in enumerate(filter(c -> occursin("using OteraEngine", c) && !occursin("Pkg.add", c), readme_examples()))
    mktempdir() do dir
      cd(() -> quiet(() -> include_string(Module(), code, "README.md")), dir)
      @test isfile(joinpath(dir, "dune", "triangle.hh"))
    end
  end

  @testset "default_chooser" begin
    e(id, year) = BibInternal.Entry(id, Dict("_type" => "article", "year" => string(year), "title" => "t", "journal" => "j", "author" => "A. B"))
    file = joinpath(ROOT, "rules", "compact", "WV15", "triangle", "5-7.yml")
    qr = expand(last(readRule(BigFloat, file)))
    a = (qr = qr, reference = e("WV15", 2015), original = [e("Rad48", 1948)], note = nothing, path = "b")
    b = (qr = qr, reference = e("Pap15", 2015), original = BibInternal.Entry[], note = nothing, path = "a")
    c = (qr = qr, reference = e("LJ75", 1975), original = BibInternal.Entry[], note = nothing, path = "c")
    @test default_chooser(a, b)
    @test !default_chooser(b, a)
    @test default_chooser(a, c)
    @test default_chooser(c, b)
    @test sort([b, c, a]; lt = default_chooser) == [a, c, b]
    # the location of the database does not matter
    @test default_chooser((; c..., path = "z/A/triangle/1.yml"), (; c..., path = "b/B/triangle/1.yml"))

    # full symmetry wins over an older publication
    s = (qr = qr, reference = e("WV15", 2015), original = BibInternal.Entry[], note = nothing, symmetric = true, path = "d")
    n = (qr = qr, reference = e("Rad48", 1948), original = BibInternal.Entry[], note = nothing, symmetric = false, path = "a")
    @test default_chooser(s, n)
    @test !default_chooser(n, s)
  end

  @testset "isFullySymmetric" begin
    sym = expand(last(readRule(BigFloat, joinpath(ROOT, "rules", "compact", "WV15", "triangle", "5-7.yml"))))
    asym = expand(conical_rule(BigFloat))
    @test isFullySymmetric(sym)
    @test isFullySymmetric(transform(sym, duneReferenceElement(Triangle())))
    @test !isFullySymmetric(asym)
  end
end
