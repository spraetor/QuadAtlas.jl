# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT


@testset "Dune reference element" begin
  rules_root = joinpath(@__DIR__, "..", "..", "rules")

  record, cqr = readRule(Float64, joinpath(rules_root, "compact", "WV15", "triangle", "4-6.yml"))
  oqr = optimize(cqr)
  qr = expand(oqr)
  @test testQuadratureRule(qr)

  dune_qr = transform(qr, duneReferenceElement(domain(qr)))
  @test testWeights(dune_qr)
  @test testQuadratureRule(dune_qr)

  # transformation to the Dune reference element preserves exactness on all domains
  for file in ("WV15/hexahedron/5-14.yml", "WV15/quadrilateral/11-28.yml",
               "WV15/prism/5-16.yml", "WV15/pyramid/5-15.yml",
               "WV15/tetrahedron/5-14.yml", "WV15/triangle/5-7.yml")
    record, rule = readRule(BigFloat, joinpath(rules_root, "compact", file))
    qr = expand(rule)
    dune_qr = transform(qr, duneReferenceElement(domain(qr)))
    @test testWeights(dune_qr; tol=big"1e-12")
    @test testQuadratureRule(dune_qr; tol=big"1e-12")
  end
end

@testset "Data for templates" begin
  rules_root = joinpath(@__DIR__, "..", "..", "rules")
  record, rule = readRule(BigFloat, joinpath(rules_root, "compact", "WV15", "triangle", "5-7.yml"))
  qr = transform(expand(rule), duneReferenceElement(rule.domain))
  data = _template_data(qr, 40)
  @test (data["dim"], data["region"], data["degree"], data["quality"]) == (2, "simplex", 5, "PI")
  @test data["properties"] == ["positive", "inside", "symmetric"]
  @test parse(BigFloat, data["accuracy"]) < big"1e-30"
  @test length(data["coordinates"]) == length(data["weights"]) == 7
  @test sum(w -> parse(BigFloat, w), data["weights"]) ≈ 0.5 atol=1e-32
end
