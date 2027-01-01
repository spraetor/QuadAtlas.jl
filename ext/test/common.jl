# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT


function read_expanded(file)
  record, rule = readRule(file)
  return record, rule, expand(rule)
end

@testset "Common utilities" begin
  rules_root = joinpath(@__DIR__, "..", "..", "rules")

  # compact rule with weights
  file = joinpath(rules_root, "compact", "WV15", "triangle", "4-6.yml")
  record, rule, qr = read_expanded(file)

  # compact rule that expands on read
  file2 = joinpath(rules_root, "compact", "WV15", "tetrahedron", "1-1.yml")
  record2, rule2, qr2 = read_expanded(file2)

  # compact rule without weights
  file3 = joinpath(rules_root, "compact", "Gun75", "triangle", "7-14.yml")
  record3, rule3, qr3 = read_expanded(file3)

  @test (record.reference, record2.reference, record3.reference) == ("WV15", "WV15", "Gun75")
  @test (length(qr), length(qr2), length(qr3)) == (6, 1, 14)
  @test _format_orbits(rule) == "2 s21" && _format_orbits(rule3) == "5 m23, 4 plain"
  @test _format_accuracy(6.4e-33) == "6.4e-33" && _format_accuracy(0) == "0"

  # the text for a source contains the status once
  source(status, note) = _format_source(RuleRecord(; reference="WV15", quality="PI", digits=16, status, note))
  @test source("published", nothing) == "[WV15](@cite) (published)"
  @test source("refined", "refined from 16 digits") == "[WV15](@cite) (refined from 16 digits)"
  @test source("corrected", "sign of a | b") == "[WV15](@cite) (corrected, sign of a \\| b)"
end
