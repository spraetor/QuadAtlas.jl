# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Improve the accuracy of the rotationally symmetric rules on the triangle by
# Papanicolopulos [Pap16], in the number type Double64.
#
# Input:  a rule file. The rules with orbits of the kind `a3` in rules/external/compact/Pap16/triangle were
#         improved with this script. They have been refined further since, so do not apply this to
#         them again.
# Output: `fix_rule(file, fileOut)` writes the optimized rule, by default to the same file.
#
#   julia --project=rules -L rules/import/Pap16/fix_rule.jl

using QuadAtlas
using NonlinearSolve: NonlinearSolve
using DoubleFloats: Double64

function fix_rule(file::AbstractString, fileOut::AbstractString=file)
  record, rule = readRule(Double64, file)
  optimized = optimize(rule; show_trace=true).rule
  qr = expand(optimized)
  @assert testWeights(qr)
  @assert testQuadratureRule(qr)
  writeRule(fileOut, RuleRecord(record, optimized; status="refined", digits=31), optimized)
end
