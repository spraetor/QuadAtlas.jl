# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using QuadAtlas
using QuadAtlas: _format_errors, _format_number, _parse, _significant_digits
using StaticArrays: SVector
using Test
import JSON, JSONSchema, YAML

const RULES_ROOT = joinpath(@__DIR__, "..", "rules")
const FORMAT_PAGE = joinpath(@__DIR__, "..", "docs", "src", "format.md")

# The rules on the documentation page. The last one is not complete, but valid.
yaml_blocks() = [m[1] for m in eachmatch(r"```yaml\n(.*?)```"s, read(FORMAT_PAGE, String))]
format_examples() = filter(startswith("schema:"), yaml_blocks())

json_schema(name="v2") = JSONSchema.Schema(JSON.parsefile(joinpath(RULES_ROOT, "schema", "$name.schema.json")))

@testset "Numbers in rule files" begin
  @test _format_number(0.25, 5) == "2.5e-01"
  @test _format_number(-1.0, 5) == "-1e+00"
  @test _format_number(100.0, 5) == "1e+02"
  @test _format_number(0.0, 5) == "0"
  @test _format_number(1//3, 40) == "3." * "3"^39 * "e-01"
  @test _format_number(big"1e-120", 3) == "1e-120"
  @test_throws ArgumentError _format_number(NaN, 5)

  exact(s) = _parse(Rational{BigInt}, s)
  @test exact("-1.25e-01") == -1//8
  @test exact("12.50E+2") == 1250 && exact("3") == 3 && exact("0.5") == 1//2
  @test_throws ArgumentError exact("1/2")
  @test _significant_digits("1.2500e-01") == _significant_digits(exact("1.25e-01")) == 3
  @test _significant_digits("0.00e+00") == _significant_digits(exact("0")) == 1
  @test _significant_digits(exact("1.01e+05")) == 3
  @test_throws ArgumentError _significant_digits(big(1)//3)
end

@testset "Examples of the file format" begin
  examples = format_examples()
  @test length(examples) == 6
  for text in examples
    data = YAML.load(text)
    @test _format_errors(data) == String[]
    expanded = haskey(data, "points")
    @test JSONSchema.isvalid(json_schema("v2"), data) == !expanded
    @test JSONSchema.isvalid(json_schema("v2-expanded"), data) == expanded
    record, rule = readRule(BigFloat, data)
    @test ruleText(record, rule) == text
    @test last(readRule(data)) isa (expanded ? QuadratureRule{<:Any,Float64} : CompactQuadratureRule{<:Any,Float64})
  end

  # all but the last one are complete
  mktempdir() do dir
    for (i, text) in enumerate(examples[1:5])
      file = joinpath(dir, "$i.yml")
      write(file, text)
      @test validateRule(file) == String[]
      record, rule = readRule(BigFloat, file)
      @test RuleRecord(record, rule) == record
      qr = rule isa QuadratureRule ? rule : expand(rule)
      @test testWeights(qr; tol=1e-15) && testQuadratureRule(qr; tol=1e-15)
      writeRule(file, record, rule)
      @test read(file, String) == text
    end
  end

  # the other example is an entry of the credits
  credit = YAML.load(only(filter(!startswith("schema:"), yaml_blocks())))
  @test only(credit) in YAML.load_file(joinpath(RULES_ROOT, "credits.yml"))

  # the first example is the rule in the database
  rule = CompactQuadratureRule(BigFloat, YAML.load(first(examples)))
  old = CompactQuadratureRule(BigFloat, YAML.load_file(joinpath(RULES_ROOT, "compact", "WV15", "triangle", "5-7.yml")))
  @test maximum(abs, orbitParameters(rule) - orbitParameters(old)) < 1e-70
  @test maximum(abs, orbitWeights(rule) - orbitWeights(old)) < 1e-70
end

# The words, constants and numbers of the format are defined in the package and in both JSON schemas. They
# must be the same.
@testset "The JSON schemas and the package agree ($name)" for (name, extra) in ("v2" => ["orbit_basis", "orbits"], "v2-expanded" => ["points"])
  schema = JSON.parsefile(joinpath(RULES_ROOT, "schema", "$name.schema.json"))
  fields = schema["properties"]
  F = QuadAtlas
  words(x) = sort!(String[w for w in x])
  @test words(fields["domain"]["enum"]) == words(keys(F.RULE_DOMAINS))
  @test words(fields["family"]["items"]["enum"]) == words(F.RULE_FAMILIES)
  @test words(fields["status"]["enum"]) == words(F.RULE_STATUS)
  @test words(fields["quality"]["enum"]) == words(F.RULE_QUALITIES)
  @test all(fields["verification"]["properties"][string(key)]["const"] == F.RULE_VERIFICATION[key] for key in keys(F.RULE_VERIFICATION))
  @test words(schema["required"]) == words(["schema", "source", "domain", "degree", "status", "quality", "verification", "digits", "weight_convention", extra...])
  number = Regex(schema["\$defs"]["number"]["pattern"])
  for x in ("0", "1e+00", "-1.25e-01", "1e-120", "2.5e+100", "-0", "0e+00", "1.0e+00", "1.50e+00", "+1e+00", "1e0", "1e+0", "1E+00",
            "0.1", "12e+00", "1.e+00", ".5e+00", "01e+00", "NaN", "Inf", "", " 1e+00", "1e+00 ", "1e--01")
    @test occursin(number, x) == F._is_number(x)
  end
end

# Both types of files have the same common fields. Only the values of the weight convention are different.
@testset "Common fields of the JSON schemas" begin
  compact, expanded = (JSON.parsefile(joinpath(RULES_ROOT, "schema", "$name.schema.json")) for name in ("v2", "v2-expanded"))
  common = intersect(keys(compact["properties"]), keys(expanded["properties"]))
  @test issetequal(setdiff(keys(compact["properties"]), common), ["orbit_basis", "orbits"])
  @test issetequal(setdiff(keys(expanded["properties"]), common), ["frame", "points"])
  @test all(compact["properties"][key] == expanded["properties"][key] for key in common if key != "weight_convention")
  @test all(compact["\$defs"][key] == expanded["\$defs"][key] for key in keys(expanded["\$defs"]) if haskey(compact["\$defs"], key))
end

# Changes of the fields that both types of files have. The validator, the JSON schema and the reader must
# agree. Only the relation of the error and the status is not in the JSON schemas.
@testset "Common fields in both types of files" begin
  changes = [
    ("valid", d -> nothing, true, true),
    ("degree 0", d -> d["degree"] = 0, true, true),
    ("optional fields", d -> (d["note"] = "a: 'b'"; d["family"] = ["gauss", "analytic"]; d["source"]["locator"] = "Table 1"), true, true),
    ("corrected", d -> (d["status"] = "corrected"; d["note"] = "sign"), true, true),
    ("error at the limit", d -> d["verification"]["value"] = "1e-08", true, true),
    ("error above the limit", d -> d["verification"]["value"] = "1.1e-08", false, true),
    ("broken", d -> (d["status"] = "broken"; d["note"] = "wrong"; d["verification"]["value"] = "1.1e-08"), true, true),
    ("broken at the limit", d -> (d["status"] = "broken"; d["note"] = "wrong"; d["verification"]["value"] = "1e-08"), false, true),
    ("negative error", d -> d["verification"]["value"] = "-1e-20", false, false),
    ("corrected without note", d -> (d["status"] = "corrected"; delete!(d, "note")), false, false),
    ("unknown field", d -> d["dim"] = 2, false, false),
    ("degree as float", d -> d["degree"] = 1.5, false, false),
    ("no digits", d -> d["digits"] = 0, false, false),
    ("same family twice", d -> d["family"] = ["gauss", "gauss"], false, false),
    ("key with a space", d -> d["source"]["reference"] = "WV 15", false, false),
    ("empty note", d -> d["note"] = "", false, false),
    ("quality", d -> d["quality"] = "PC", false, false),
  ]
  record, rule = readRule(BigFloat, joinpath(RULES_ROOT, "compact", "WV15", "triangle", "2-3.yml"))
  qr = expand(rule)
  texts = ("v2" => ruleText(record, rule), "v2-expanded" => ruleText(RuleRecord(record, qr), qr))
  @testset "$schema: $name" for (schema, text) in texts, (name, change, valid, in_schema) in changes
    data = YAML.load(text)
    change(data)
    @test isempty(_format_errors(data)) == valid
    @test JSONSchema.isvalid(json_schema(schema), data) == in_schema
    valid ? (@test readRule(data) isa Tuple) : (@test_throws RuleFormatError readRule(data))
  end

  # the limit is applied to the rounded error
  is_broken = QuadAtlas._is_broken
  @test !is_broken(1.04e-8) && !is_broken(big"1.04e-8") && is_broken(1.06e-8) && is_broken(NaN) && !is_broken(0.0)
end

# Each change must be found by the validator with the given text, and by the JSON schema if it can
# express the condition.
@testset "Errors in rule files" begin
  text = first(format_examples())
  schema = json_schema()
  changes = [
    ("unknown field", "accuracy: unknown", d -> d["accuracy"] = "1e-3", true),
    ("version", "schema: expected 2", d -> d["schema"] = 3, true),
    ("missing field", "degree: the field is missing", d -> delete!(d, "degree"), true),
    ("negative degree", "degree: expected", d -> d["degree"] = -1, true),
    ("boolean degree", "degree: expected", d -> d["degree"] = true, true),
    ("source as string", "source: expected a mapping", d -> d["source"] = "WV15", true),
    ("no reference", "source.reference: the field is missing", d -> delete!(d["source"], "reference"), true),
    ("empty list", "source.original: expected", d -> d["source"]["original"] = [], true),
    ("text in two lines", "source.locator: expected", d -> d["source"]["locator"] = "a\nb", true),
    ("unknown domain", "domain: expected one of", d -> d["domain"] = "simplex", true),
    ("other domain", "orbits[1].kind: expected one of", d -> d["domain"] = "tetrahedron", true),
    ("family", "family: expected", d -> d["family"] = ["other"], true),
    ("status", "status: expected one of", d -> d["status"] = "converted", true),
    ("broken without note", "note: the field is missing", d -> (d["status"] = "broken"; delete!(d, "note")), true),
    ("broken with small error", "status: a rule is broken", d -> (d["status"] = "broken"; d["note"] = "wrong"), false),
    ("large error", "status: a rule is broken", d -> d["verification"]["value"] = "1e-03", false),
    ("quality as boolean", "quality: expected one of", d -> d["quality"] = false, true),
    ("metric", "verification.metric: expected", d -> d["verification"]["metric"] = "l2", true),
    ("catalog", "orbit_basis: expected", d -> d["orbit_basis"] = "FEQR-v2", true),
    ("weights", "weight_convention: expected", d -> d["weight_convention"] = "legacy", true),
    ("no orbits", "orbits: expected", d -> d["orbits"] = [], true),
    ("unknown kind", "orbits[2].kind: expected one of", d -> d["orbits"][2]["kind"] = "s22", true),
    ("order of the orbits", "orbits[3].kind: the orbits are not in the order", d -> reverse!(d["orbits"]), false),
    ("too many parameters", "orbits[2].parameters: expected a list of 1", d -> push!(d["orbits"][2]["parameters"], "1e-01"), true),
    ("no parameters", "orbits[2].parameters: the field is missing", d -> delete!(d["orbits"][2], "parameters"), true),
    ("parameters without need", "orbits[1].parameters: orbits of the kind s3", d -> d["orbits"][1]["parameters"] = [], true),
    ("number without quotes", "orbits[1].weight: expected a string", d -> d["orbits"][1]["weight"] = 0.225, true),
    ("trailing zero", "orbits[1].weight: expected a string", d -> d["orbits"][1]["weight"] = "2.250e-01", true),
    ("too many digits", "orbits[2].weight: expected a string", d -> d["digits"] = 10, false),
    ("one weight missing", "orbits[2].weight: either all", d -> delete!(d["orbits"][2], "weight"), true),
  ]
  @testset "$name" for (name, message, change, in_schema) in changes
    data = YAML.load(text)
    change(data)
    errors = _format_errors(data)
    @test any(startswith(message), errors)
    @test JSONSchema.isvalid(schema, data) == !in_schema
    @test_throws RuleFormatError readRule(data)
  end
  @test _format_errors("text") == ["expected a mapping, got String"]
  @test occursin("  degree: the field is missing", sprint(showerror, RuleFormatError(["degree: the field is missing"])))

  # problems that need the text or a computation
  mktempdir() do dir
    file = joinpath(dir, "rule.yml")
    check(replacement; kwargs...) = (write(file, replace(text, replacement)); validateRule(file; kwargs...))
    @test check("quality: 'PI'" => "quality: PI") == ["the text is not in the standard form, write the file with `writeRule`"]
    @test check("'PI'" => "'PB'") == ["quality: expected PI, got PB"]
    @test check("'PI'" => "'PB'"; verify=false) == String[]
    # the record has the text of the file, the rule its own properties
    record, rule = readRule(YAML.load(replace(text, "'PI'" => "'NB'")))
    @test record.quality == "NB" && getQuality(expand(rule)) == :PI && isPI(expand(rule))
    @test only(check("8.1e-64" => "8.1e-61")) == "verification.value: expected 8.1e-64, got 8.1e-61"
    @test startswith(only(check("schema: 2" => "schema: ['")), "not a YAML file")
  end
end

@testset "Write rules" begin
  tri = Triangle()
  s3, s21 = orbitKind(tri, :s3), orbitKind(tri, :s21)
  # the orbits are sorted by their kind, but the order in each kind is kept
  rule = CompactQuadratureRule(tri, 2, [OrbitBlock(s21, (0.4,), 0.1), OrbitBlock(s21, (0.1,), 0.2), OrbitBlock(s3, (), 0.1)])
  record = RuleRecord(rule; reference="TEST", digits=15, status="broken", note="it's a test")
  record2, rule2 = readRule(YAML.load(ruleText(record, rule)))
  @test record2 == record
  @test eachorbit(rule2) == eachorbit(rule)[[3, 1, 2]]
  @test_throws ArgumentError ruleText(RuleRecord(record, rule; digits=17), rule)
  @test_throws RuleFormatError ruleText(RuleRecord(record, rule; status="refined"), rule)

  # without weights
  points = withoutWeights(CompactQuadratureRule(tri, 2, [OrbitBlock(s21, (big(1)/6,))]))
  record = RuleRecord(points; reference="TEST", digits=40)
  @test record.quality == "PI" && record.accuracy < 1e-39
  @test !hasWeights(last(readRule(YAML.load(ruleText(record, points)))))

  # the boundary has a tolerance, exact rules have no error
  vertices = CompactQuadratureRule(tri, 1, [OrbitBlock(s21, (big"1e-14",), big(1)/3)])
  @test RuleRecord(vertices; reference="TEST", digits=30).quality == "PB"
  center = CompactQuadratureRule(tri, 1, [OrbitBlock(s3, (), big(1))])
  @test iszero(RuleRecord(center; reference="TEST", digits=5).accuracy)

  # a failed write does not change the file
  mktempdir() do dir
    file = joinpath(dir, "rule.yml")
    write(file, "old")
    @test_throws ArgumentError writeRule(file, RuleRecord(; reference="TEST", quality="PI", digits=5), center)
    @test read(file, String) == "old"
  end
end

# A few files of version 1 from the time before the database was converted
@testset "Convert files of version 1" begin
  exact = Rational{BigInt}
  dir = joinpath(@__DIR__, "data", "v1")
  @testset "$f" for f in readdir(dir)
    data = YAML.load_file(joinpath(dir, f))
    record, rule = readRule(exact, data)
    @test record.reference == data["reference"] && record.original == get(data, "original", [])
    # The file of the database has the same numbers, or is refined: then it agrees up to the rounding of the old numbers.
    record2, rule2 = readRule(exact, joinpath(RULES_ROOT, "compact", split(f, '_')...))
    @test [b.kind for b in eachorbit(rule2)] == [b.kind for b in eachorbit(rule)]
    if record2.digits == record.digits
      @test eachorbit(rule2) == eachorbit(rule)
    else
      @test record2.status == "refined" && record2.digits > record.digits
      @test maximum(abs, orbitParameters(rule2) - orbitParameters(rule); init=0//1) < 1e-32
      @test maximum(abs, orbitWeights(rule2) - orbitWeights(rule)) < 1e-32
    end
    # with BigFloat, no digits are lost if the rule is written in the new format
    record3, rule3 = readRule(BigFloat, data)
    @test eachorbit(last(readRule(exact, YAML.load(ruleText(RuleRecord(record3, rule3), rule3))))) == eachorbit(rule)
  end
end

@testset "Files with all points" begin
  read_compact(T, file) = readRule(T, joinpath(RULES_ROOT, "compact", file))
  distance(q1, q2) = max(maximum(maximum(abs, Vector(x - y)) for (x, y) in zip(q1.points, q2.points)), maximum(abs, q1.weights - q2.weights))

  @testset "$file" for file in ("WV15/triangle/5-7.yml", "WV15/quadrilateral/5-8.yml", "WV15/tetrahedron/5-14.yml",
      "WV15/hexahedron/5-14.yml", "WV15/prism/2-5.yml", "WV15/pyramid/5-15.yml", "LJ75/triangle/2-4.yml")
    record, rule = read_compact(BigFloat, file)
    canonical_rule = expand(rule)
    for (frame, ref) in ("FEQR" => ReferenceElement(rule.domain), "DUNE" => duneReferenceElement(rule.domain))
      qr = transform(canonical_rule, ref)
      new = RuleRecord(record, qr)
      # the quality does not depend on the rounding of points on the boundary
      @test (new.quality, new.reference, new.digits) == (record.quality, record.reference, record.digits)
      @test new.accuracy < 1e-14
      text = ruleText(new, qr)
      data = YAML.load(text)
      @test get(data, "frame", "FEQR") == frame
      @test JSONSchema.isvalid(json_schema("v2-expanded"), data)
      record2, qr2 = readRule(BigFloat, data)
      @test record2 == new && ruleText(record2, qr2) == text
      @test string(getQuality(qr2)) == record.quality
      @test qr2.ref.coordinates == ref.coordinates
      @test volume(qr2.ref) ≈ volume(ref) rtol=1e-70
      @test distance(qr2, qr) < 1e-31
      @test last(readRule(data)) isa QuadratureRule{typeof(rule.domain),Float64}
    end
  end

  # a point and a line, written from Float64
  point = QuadratureRule(Point(), 0, [zeros(SVector{0,Float64})], [1.0])
  @test occursin("  - coordinates: []\n    weight: '1e+00'\n", ruleText(RuleRecord(point; reference="TEST", digits=5), point))
  @test !occursin("frame", ruleText(RuleRecord(point; reference="TEST", digits=5), point))
  gauss = QuadratureRule(Line(), 3, [SVector(-1/sqrt(3)), SVector(1/sqrt(3))], [1.0, 1.0])
  record = RuleRecord(gauss; reference="TEST", digits=15)
  @test record.accuracy < 1e-14 && record.quality == "PI"
  @test_throws ArgumentError ruleText(RuleRecord(gauss; reference="TEST", digits=17), gauss)

  @testset "Errors" begin
    record, rule = read_compact(BigFloat, "WV15/triangle/5-7.yml")
    qr = transform(expand(rule), duneReferenceElement(rule.domain))
    text = ruleText(RuleRecord(record, qr), qr)
    changes = [
      ("points[2].coordinates: expected a list of 2", d -> pop!(d["points"][2]["coordinates"]), true),
      ("points[1].weight: the field is missing", d -> delete!(d["points"][1], "weight"), true),
      ("points[1].x: unknown field", d -> d["points"][1]["x"] = "0", true),
      ("points[7].weight: expected", d -> d["points"][7]["weight"] = 0.1, true),
      ("frame: expected one of DUNE", d -> d["frame"] = "OTHER", true),
      ("weight_convention: expected reference-volume", d -> d["weight_convention"] = "unit-measure", true),
      ("orbits: unknown field", d -> d["orbits"] = [], true),
      ("points[2].weight: expected", d -> d["digits"] = 5, false),
    ]
    for (message, change, in_schema) in changes
      data = YAML.load(text)
      change(data)
      @test any(startswith(message), _format_errors(data))
      @test JSONSchema.isvalid(json_schema("v2-expanded"), data) == !in_schema
      @test_throws RuleFormatError readRule(data)
    end
    # a wrong quality, and a weight that was changed: the properties are computed from the numbers
    data = YAML.load(text)
    data["quality"] = "NO"
    @test first(readRule(data)).quality == "NO" && isPI(last(readRule(data)))
    data = YAML.load(text)
    data["points"][1]["weight"] = "-2e+00"
    record2, qr2 = readRule(data)
    @test record2.quality == "PI" && !isPI(qr2) && getQuality(qr2) == :NI
    # the other type of rule
    @test QuadratureRule(BigFloat, YAML.load(text)) isa QuadratureRule{Triangle,BigFloat}
    @test_throws ArgumentError CompactQuadratureRule(YAML.load(text))
    @test_throws ArgumentError QuadratureRule(YAML.load(ruleText(record, rule)))
  end

  # The two schemas have the same definitions of the common fields
  schemas = [JSON.parsefile(joinpath(RULES_ROOT, "schema", "$name.schema.json")) for name in ("v2", "v2-expanded")]
  common = setdiff(keys(schemas[1]["properties"]), ["orbit_basis", "weight_convention", "orbits"])
  @test all(schemas[1]["properties"][key] == schemas[2]["properties"][key] for key in common)

  @testset "Version 1: $f" for f in readdir(joinpath(@__DIR__, "data", "v1-expanded"))
    data = YAML.load_file(joinpath(@__DIR__, "data", "v1-expanded", f))
    record, qr = readRule(BigFloat, data)
    record2, rule = read_compact(BigFloat, joinpath(split(f, '_')...))
    @test (record.reference, record.original, record.note, record.quality) == ("WV15", get(data, "original", []), "expanded", "PI")
    @test record.digits == (occursin("triangle", f) ? 41 : 33)   # without trailing zeros
    @test qr isa QuadratureRule && isPI(qr) && qr.degree == rule.degree
    @test distance(qr, expand(rule)) < 1e-32   # the rule of the database has more digits
  end
end
