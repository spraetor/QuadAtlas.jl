# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Compare the rules in rules/compact with the numbers of their sources in rules/published.
#
#   julia --project=rules rules/compare_published.jl
#
# For each rule, there must be a published one with the same name, orbits and orientation. A refined rule must be the published one up to the
# rounding of the printed digits, or of the digits in our file if the source has more. If the printed rule is less accurate than its digits, a change of 100 times its error is allowed. In rules
# with the status `corrected`, only the points are compared. The exit code is 1 if there are problems. No file is changed.

using QuadAtlas
include("roots.jl")
include("accept.jl")

const ERROR_FACTOR = 100

# The reason why `rule` is not the published rule, or `nothing`
function published_difference(record, rule, published_record, published)
  record.reference == published_record.reference && rule.domain == published.domain && rule.degree == published.degree ||
    return "another reference, domain or degree"
  _kinds(rule) == _kinds(published) || return "other orbits"
  change = rule_change(published, rule)
  difference = record.status == "corrected" ? change.points : max(change.points, change.weights)
  # the error of a broken rule does not tell anything about the accuracy of its points
  error = published_record.status == "broken" ? 0 : published_record.accuracy
  limit = max(rounding_change(published_digits(published_record)), rounding_change(record.digits), ERROR_FACTOR * error)
  difference <= limit || return "the difference $(_number(difference)) is larger than $(_number(limit))"
  return nothing
end

function compare_published(root=first(rule_roots()), published_root=PUBLISHED_RULES)
  names(dir) = sort!([relpath(joinpath(d, f), dir) for (d, _, files) in walkdir(dir) for f in files if endswith(f, ".yml")])
  rules, published = names(root), names(published_root)
  problems = ["$name: no published numbers" for name in setdiff(rules, published)]
  append!(problems, "$name: only the published numbers" for name in setdiff(published, rules))
  for name in intersect(rules, published)
    reason = published_difference(readRule(BigFloat, joinpath(root, name))..., readRule(BigFloat, joinpath(published_root, name))...)
    isnothing(reason) || push!(problems, "$name: $reason")
  end
  return problems
end

function main(args)
  problems = compare_published()
  foreach(println, problems)
  println("$(length(problems)) problems")
  return isempty(problems)
end

if abspath(PROGRAM_FILE) == @__FILE__
  main(ARGS) || exit(1)
end
