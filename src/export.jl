# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Functions that are available in the extension QuadAtlasExportExt, when BibFormatter, BibInternal, BibParser and OteraEngine are loaded.

"""
    generate(template::AbstractString, rules::AbstractVector, out_dir::AbstractString;
             domains, bib, refOut, strict=false, precision=32, tol=1e-8, extra_fields=Dict())

Write a table of quadrature rules for each domain with a `template`, for example the header files for DUNE. This function is only available after loading the packages BibFormatter, BibInternal,
BibParser and OteraEngine.

The `rules` are pairs `degree => info` as returned by [`selectRules`](@ref), for one or several domains. A [`RuleInfo`](@ref) without a degree is used for its own
degree. The table of a domain returns for each degree the rule that was selected for it, and for other degrees the next rule with a higher degree.

Every rule is checked in three stages. In each of them, the weights must sum up to the volume of the reference element, and the rule must integrate
all polynomials up to its degree exactly, see [`quadratureAccuracy`](@ref):

1. `expand`: the rule of the file on the canonical reference element, with the limit `1e-8` for the error as in the rule files
2. `transform`: the rule on the reference element `refOut`, with the same limit
3. `output`: the rounded numbers that are written to the output, with the limit `tol`. The quality and the symmetry of the rounded rule must be the same as in the
   `RuleInfo`. The symmetry is checked up to the rounding error.

A rule that fails is left out, so the next rule of a higher degree is used. A summary of all failures is printed at the end. The files are only written when all
rules are checked, and with `strict` only if there are no failures. An existing file is replaced by a complete new one.

A rule of degree 0 counts as a failure (`degree_zero`): a rule for constants is never better than one of degree 1 with one point. The templates use the rule of
the lowest positive degree for degree 0.

The templates receive per rule:
- `rule["id"]`: the identifier of the rule
- `rule["dim"]`, `rule["region"]`, `rule["degree"]`, `rule["npoints"]`, `rule["quality"]`
- `rule["symmetric"]`: `"true"`, `"false"`, or `"unknown"` on prisms and pyramids, see [`isFullySymmetric`](@ref)
- `rule["accuracy"]`: the accuracy of the rounded numbers, see [`quadratureAccuracy`](@ref)
- `rule["comment"]`: a line with these properties, except the identifier, in the form `key = value, key = value`
- `rule["margin"]`, `rule["amplification"]`: see [`RuleInfo`](@ref)
- `rule["coordinates"]`, `rule["weights"]`: the rule on the reference element `refOut`, as strings
- `rule["properties"]`: the properties of the rule, see [`getProperties`](@ref), and `"symmetric"` or `"asymmetric"` if this is known
- `rule["reference"]`: the formatted source of the coefficients
- `rule["original"]`: vector of formatted first publications. It is empty if they are unknown, or if the first publication is the same as `reference`.
- `rule["note"]`: free-text note, or `nothing`
- `rule["reference_key"]`, `rule["original_keys"]`: the corresponding bibtex keys

Keyword arguments:
- `domains`: the domains for which a file is written, by default those of the rules. A file without rules throws an error for all degrees
- `bib`: BibTeX file used to format references included in the generated output
- `refOut`: maps a domain to the reference element used for the exported rule, for example [`duneReferenceElement`](@ref)
- `strict`: throw an error if any rule fails the verification, and do not write any file
- `precision`: number of digits after the decimal point, by default 32. The precision of `BigFloat` must be sufficient for them
- `tol`: the largest error of the rounded rules, by default `1e-8`. It depends on the number type for which
  the output is used and must be larger than the rounding error, about `10.0^-precision`
- `extra_fields`: a dictionary with further fields of `rule` in the templates

Returns a `NamedTuple` with the fields `failures` (vector of named tuples `(id, stage, error, reference)`, where `stage` is for example
`:output_polynomials`, `error` the measured error or `nothing`, and `reference` the source of the rule) and `tables` (dictionary from the domain, for example `:triangle`, to
a vector with the `RuleInfo` for each degree, or `missing` if the next rule is used).

# Example
```julia
using QuadAtlas, BibFormatter, BibInternal, BibParser, OteraEngine

rules = selectRules(RuleAtlas(), Triangle(); degrees=1:20, quality=:PI, symmetric=true)
template = joinpath(pkgdir(QuadAtlas), "ext", "dune.templ.hh")
generate(template, rules, "dune"; refOut=duneReferenceElement, precision=64)
```
"""
function generate end

function generate_rule_overview end
