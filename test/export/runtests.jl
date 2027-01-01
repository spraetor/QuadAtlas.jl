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

# The best PI rules of all domains in a directory
pi_rules(dir; kwargs...) = (atlas = RuleAtlas(dir); mapreduce(Ω -> selectRules(atlas, Ω; quality=:PI, kwargs...), vcat, unique(info.domain for info in atlas)))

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
      rules = pi_rules(in_dir)
      @test !any(info.id == "broken_3-3" for (_, info) in rules)
      res = generate(joinpath(ROOT, "ext", "dune.templ.hh"), rules, out_dir; refOut = duneReferenceElement, precision = 34)

      failure = only(res.failures)
      @test (failure.id, failure.stage) == ("wrong_3-3", :expand_polynomials)

      # the files are at another place, but the rule is the same: Rad48 for the 7-point rule
      tri = res.tables[:triangle]
      @test tri[5].original == ["Rad48"]
      @test ismissing(tri[3])  # no degree-3 rule in the input set (degree 3 entry was broken)

      text = read(joinpath(out_dir, "triangle.hh"), String)
      @test occursin("// Rule from: J. Radon", text)
      @test occursin("// Coefficients from:", text)
      @test occursin(r"// dim = 2, degree = 5, npoints = 7, quality = PI, symmetric = true, accuracy = \d\.\de-\d+\n", text)
      @test occursin("// Source: K. Gatermann", text)   # the source is the first publication
      @test occursin("Rule from: A. H. Stroud", text)
      @test occursin("// Rule from: NoSuchKey99", read(joinpath(out_dir, "tetrahedron.hh"), String))
      for D in ("triangle", "tetrahedron", "quadrilateral")
        @test isfile(joinpath(out_dir, D * ".hh"))
      end
      @test length(readdir(out_dir)) == 3   # no file for the cube, its rule is not PI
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
      run(rules, out) = generate(joinpath(ROOT, "ext", "dune.templ.hh"), rules, joinpath(dir, out); refOut = duneReferenceElement, precision = 34)
      tet = run(pi_rules(in_dir), "out").tables[:tetrahedron]
      @test ismissing(tet[4])
      @test tet[5].degree == 5
      @test tet[3].degree == 3
      text = read(joinpath(dir, "out", "tetrahedron.hh"), String)
      # case 4 falls through to case 5
      @test occursin(r"case 4:\s*case 5:", text)

      @test run(pi_rules(in_dir; by=:degree), "out2").tables[:tetrahedron][4].degree == 4
    end
  end

  # A selection can be written by hand. The table has exactly the selected rules, also if a rule of higher degree is used for a lower one.
  @testset "Tables of a selection" begin
    atlas = RuleAtlas()
    a, b, c = (atlas["WV15/triangle/$name"] for name in ("2-3", "4-6", "5-7"))
    template = joinpath(ROOT, "ext", "julia.templ.jl")
    mktempdir() do dir
      run(rules; kwargs...) = redirect_stdout(() -> generate(template, rules, dir; kwargs...), devnull)
      table = run([a, c]).tables[:triangle]
      @test isequal(table, [missing, a, missing, missing, c])
      table = run([1 => c, 2 => a, 4 => b, 5 => c]).tables[:triangle]
      @test isequal(table, [c, a, missing, b, c])
      m = Module()
      Base.include(m, joinpath(dir, "triangle.jl"))
      rule(degree) = Base.invokelatest(Base.invokelatest(getglobal, m, :TriangleQuadRule), degree)
      @test [(r.degree, length(r.weights)) for r in rule.(1:5)] == [(5, 7), (2, 3), (4, 6), (4, 6), (5, 7)]

      @test_throws "only degree 2" run([3 => a])
      @test_throws "Two rules are selected for degree 2" run([2 => a, 2 => b])
      @test_throws "its domain is not in" run([a]; domains=[Tetrahedron()])
      @test_throws "selectRules" run(["5-7"])
      write(joinpath(dir, "tetrahedron.jl"), "old")
      run([a])
      @test read(joinpath(dir, "tetrahedron.jl"), String) == "old"
      @test isempty(run([a]; domains=[Triangle(), Tetrahedron()]).tables[:tetrahedron])
      @test occursin("There is no quadrature rule", read(joinpath(dir, "tetrahedron.jl"), String))

      # the result is the same as that of `findRule` for each degree
      for symmetric in (:prefer, true, :any), Ω in (Quadrilateral(), Hexahedron())
        rules = selectRules(atlas, Ω; quality=:PI, symmetric)
        run(rules)
        m = Module()
        Base.include(m, joinpath(dir, string(Symbol(Ω)) * ".jl"))
        constructor = Base.invokelatest(getglobal, m, Symbol(nameof(typeof(Ω)), "QuadRule"))
        @test all(((degree, info),) -> length(Base.invokelatest(constructor, degree).weights) == info.npoints, rules)
      end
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
      rules = pi_rules(in_dir)
      run(; kwargs...) = quiet(() -> generate(template, rules, out_dir; kwargs...))

      # with 2 digits, the sum of the weights is 1.98 instead of 2. Existing files are not changed.
      @test_throws r"5-7: output_weights, error 1.00e-02, source WV15" run(precision=1, strict=true)
      @test readdir(out_dir) == ["triangle.jl"] && read(file, String) == "old"

      res = run(precision=1)
      failure = only(res.failures)
      @test failure.stage == :output_weights && failure.error ≈ 0.01 && failure.reference == "WV15"
      @test isempty(res.tables[:triangle])
      @test !occursin("parse(T", read(file, String)) && !any(endswith(".tmp"), readdir(out_dir))

      # the limit depends on the target
      @test only(run(precision=6).failures).stage in (:output_weights, :output_polynomials)
      @test isempty(run(precision=6, tol=1e-5, strict=true).failures)
      @test isempty(run(precision=16, strict=true).failures)
      @test_throws ArgumentError run(precision=100)
    end

    # The properties of the rounded rule must be those of the selection
    mktempdir() do dir
      info = RuleAtlas()["WV15/triangle/5-7"]
      changed(; values...) = RuleInfo((get(values, name, getfield(info, name)) for name in fieldnames(RuleInfo))...)
      stage(info) = only(quiet(() -> generate(template, [info], joinpath(dir, "out"))).failures).stage
      @test stage(changed(quality=:PB)) == :output_quality
      @test stage(changed(symmetric=false)) == :output_symmetry
    end
  end

  @testset "Degree zero" begin
    mktempdir() do dir
      in_dir = rule_dir(dir, "WV15/quadrilateral/3-4.yml")
      rule = CompactQuadratureRule(Line(), 0, [OrbitBlock(orbitKind(Line(), :zero1), (), big(1.0))])
      file = joinpath(in_dir, "midpoint.yml")
      writeRule(file, RuleRecord(rule; reference="TEST", digits=5), rule)
      @test isempty(validateRule(file))
      rules = collect(RuleAtlas(in_dir))
      run(; kwargs...) = quiet(() -> generate(joinpath(ROOT, "ext", "julia.templ.jl"), rules, joinpath(dir, "out"); kwargs...))
      failure = only(run().failures)
      @test failure.id == "midpoint" && failure.stage == :degree_zero
      @test_throws r"midpoint: degree_zero" run(strict=true)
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

  @testset "isFullySymmetric" begin
    sym = expand(last(readRule(BigFloat, joinpath(ROOT, "rules", "compact", "WV15", "triangle", "5-7.yml"))))
    asym = expand(conical_rule(BigFloat))
    @test isFullySymmetric(sym)
    @test isFullySymmetric(transform(sym, duneReferenceElement(Triangle())))
    @test !isFullySymmetric(asym)
  end
end
