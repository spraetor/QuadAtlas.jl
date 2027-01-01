# QuadAtlas

[![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://spraetor.github.io/QuadAtlas.jl/stable/)
[![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://spraetor.github.io/QuadAtlas.jl/dev/)
[![Build Status](https://github.com/spraetor/QuadAtlas.jl/actions/workflows/CI.yml/badge.svg?branch=main)](https://github.com/spraetor/QuadAtlas.jl/actions/workflows/CI.yml?query=branch%3Amain)
[![Coverage](https://codecov.io/gh/spraetor/QuadAtlas.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/spraetor/QuadAtlas.jl)

This julia package allows to transform compact quadrature rules, given in terms of symmetric orbits of points inside reference domains, like simplices and cubes, into full sets of quadrature points and weights. Additionally, the package provides utilities to improve the accuracy of given quadrature rules, by running an optimizer with high floating point accuracy, starting from the given set of points as initial condition.

## Installation
`QuadAtlas` is not yet registered. It can be installed directly from GitHub.
The package was named `FiniteElementQuadratureRules` before.

```julia
using Pkg

Pkg.add(url="https://github.com/spraetor/QuadAtlas.jl")
```

## Optional Export Extension
Template-based exporters and bibliography-aware helpers are provided through an optional
package extension. That keeps the core package free of `Bib*` and template-engine
dependencies.

To use the export helpers, install the optional dependencies and load them together with
`QuadAtlas`:

```julia
using Pkg
Pkg.add(url="https://github.com/spraetor/BibFormatter.jl")
Pkg.add("BibInternal")
Pkg.add("BibParser")
Pkg.add("OteraEngine")
Pkg.add(url="https://github.com/spraetor/QuadAtlas.jl")
```

The package needs Julia 1.10 or later. The environments of the tools in this repository (`rules/`,
`test/export/`) need Julia 1.11 or later.

## Main workflow for FE library developers
The main purpose of this repository is to help finite-element library developers maintain quadrature-rule tables in their own code base:

1. Read compact rules from `rules/compact/...`.
2. Expand them to full coordinates and weights.
3. Transform those rules to the reference-element convention used by your FE library.
4. Generate library-specific source/header files from a template.

The package includes generator templates for DUNE (`ext/dune.templ.hh`) and Julia (`ext/julia.templ.jl`).

## Find rules
A `RuleAtlas` has the properties of all rules in the database. `findRules` returns the rules with the given properties, and `readRule` reads the
points and weights of one of them:

```julia
using QuadAtlas

atlas = RuleAtlas()
found = findRules(atlas, Triangle(); degree=5:8, quality=:PI)   # positive weights, all points inside
findRules(atlas; reference="WV15", degree=5)                    # by source, the key in references.bib
findRules(atlas, Tetrahedron(); max_points=50, filter=info -> info.margin > 0.01)

info = first(found)
info.npoints, info.symmetric, info.accuracy
record, rule = readRule(info)
record, rule = readRule(atlas, "WV15/triangle/5-7")             # by identifier, the path of the file
```

`findRule` gives the rule with the fewest points for a degree, and `selectRules` one for each degree:

```julia
using QuadAtlas

atlas = RuleAtlas()
findRule(atlas, Triangle(), 12; quality=:PI)                                     # can have a higher degree
selectRules(atlas, Triangle(); degrees=1:20, quality=:PI, symmetric=true)        # pairs degree => rule
```

Both prefer symmetric rules. With `symmetric=true`, all rules are symmetric, if necessary with a higher degree.

In the result of `findRules`, the symmetric rules of each degree are first, then those with fewer points. The keyword `by` changes the order, for example `by=:npoints`. All
qualities are included if no `quality` is given, only broken rules are not. `RuleAtlas(directory)` opens your own rule files.

The properties are in the file `rules/index.tsv`. Update it after a change of the rule files or credits:
```
julia --project=rules rules/index.jl          # with --check, no file is changed
```

## Expand compact rules
A compact rule encodes symmetric orbits plus orbit parameters. Expanding it yields explicit quadrature coordinates and weights. The format of the rule files is described in
[docs/src/format.md](docs/src/format.md).

Example:

```julia
using QuadAtlas

root = pkgdir(QuadAtlas)   # the directory of the installed package
file = joinpath(root, "rules", "compact", "WV15", "triangle", "4-6.yml")
record, rule = readRule(BigFloat, file)
qr = expand(rule)

writeRule("4-6.yml", RuleRecord(record, qr), qr)   # a file with all points and weights
```

## Transform to another reference-element convention
Different FE libraries use different reference-element coordinate systems. Use `transform` to map one convention to another.

Example (transforming to Dune coordinates):

```julia
using QuadAtlas

root = pkgdir(QuadAtlas)
file = joinpath(root, "rules", "compact", "WV15", "triangle", "4-6.yml")
record, rule = readRule(BigFloat, file)

ref_dune = duneReferenceElement(Triangle())
qr = expand(rule, ref_dune)   # the same as transform(expand(rule), ref_dune)

writeRule("4-6-dune.yml", RuleRecord(record, qr), qr)
@assert isempty(validateRule("4-6-dune.yml"))
```

The file has as many digits as the original one, 33 in this case. So the rule must be read as `BigFloat`:
`writeRule` throws an error if the numbers have less precision than the digits to be written. To use a
rule in a computation, `readRule(file)` with the default `Float64` is sufficient.

### Precision
`readRule` keeps all digits of a file. All other functions compute with the precision of the number type, for
`BigFloat` with the current one, by default 256 bits or 77 digits. Some files have more digits (the
field `digits`). Set the precision for all steps to write them again:

```julia
using QuadAtlas

root = pkgdir(QuadAtlas)
file = joinpath(root, "rules", "compact", "TWB05", "triangle", "25-120.yml")   # 80 digits

setprecision(BigFloat, 350) do
  record, rule = readRule(BigFloat, file)
  qr = expand(rule, duneReferenceElement(Triangle()))
  writeRule("25-120-dune.yml", RuleRecord(record, qr), qr)
end
```

Rules can be used with `Float32`, `Float64`, `BigFloat` and similar types, for example those of MultiFloats.jl.
`Float16` is possible, but then points close to the boundary and nearly equal points cannot be distinguished.

## Generate FE-library specific code from templates
The `generate` and `generate_rule_overview` helpers are provided by the optional export
extension.

Example for Dune headers:

```julia
using QuadAtlas
using BibFormatter
using BibInternal
using BibParser
using OteraEngine

root = pkgdir(QuadAtlas)
template = joinpath(root, "ext", "dune.templ.hh")
rules = selectRules(RuleAtlas(), Triangle(); degrees=1:10, quality=:PI, symmetric=true)
generate(template, rules, "dune"; refOut=duneReferenceElement, precision=64)
```

This creates one output file per domain of the rules in `dune/`, here `triangle.hh`. Combine the results of `selectRules` for several domains, or change them, before
they are written.

Every rule is verified (sum of weights and exactness for all polynomials up to the rule's
degree, see `quadratureAccuracy(qr)`), and again after the transformation to the target reference element.
The rounded numbers of the output are verified as well. Their largest error is given by the keyword `tol`,
by default `1e-8`. Choose it for the number type of your library and use enough digits (`precision`).
Rules that fail are skipped and listed in a summary with the measured error. With `strict=true`, failures
are errors and no file is written. A generated table returns a rule of at least the requested
degree, also for degree 0. The degree of the rule is given in the output (`delivered_order` in DUNE,
`degree` in Julia).

### Rule selection for dune-geometry
The simplex headers for dune-geometry are generated from the whole database by
`generated/generate.jl` with the following policy:

```julia
using QuadAtlas

rules = selectRules(RuleAtlas(), Triangle(); degrees=1:50, quality=:PI, symmetric=true)
```

- Only rules with positive weights and all points strictly inside the element (quality `PI`)
  are considered. Every point must be inside by a margin of `1e-12` (see
  `boundaryMargin`): a rule with a point at distance `1e-17` from the boundary is a
  boundary rule up to the rounding of the published data.
- On simplices, squares and cubes the rules must be fully symmetric (`isFullySymmetric`: invariant under all
  symmetries of the element), so that the result of a quadrature does not depend on
  the numbering of the vertices of an element. The comment of each generated rule has its properties.
- The files contain rules up to degree 50 on the triangle and 21 on the tetrahedron (`HIGHEST_DEGREE`), to limit their size. The database
  has rules up to degree 84 and 40.
- For each degree the rule with the fewest points is selected (see `findRule`).
- Among rules with the same number of points, a fully symmetric rule wins; then the
  oldest publication wins: the earliest
  year among the first publications in `rules/credits.yml`, falling back to the year of `reference`.
- Remaining ties are broken by the file path, so the output is deterministic.
- If a rule of higher degree needs at most as many points, it is used for the lower degree
  as well, e.g. the 14-point degree-5 rule on the tetrahedron
  also serves degree 4. The generated `switch` falls through to that rule.

## Published and refined rules
The rules in `rules/compact` are refined to 64 digits where this is possible. The directory `rules/published` contains the same rules with
the numbers of their sources, in the same format and with the same file names. Use them to compare, or to repeat the refinement:

```julia
using QuadAtlas

root = pkgdir(QuadAtlas)
name = joinpath("TWB05", "triangle", "7-15.yml")
_, published = readRule(BigFloat, joinpath(root, "rules", "published", name))
_, refined = readRule(BigFloat, joinpath(root, "rules", "compact", name))
quadratureAccuracy(expand(published))                                     # 6e-13
maximum(abs, orbitParameters(published) - orbitParameters(refined))       # 5e-14
```

The script `rules/compare_published.jl` checks that all rules are still those of their sources.

## Attribution of rules
Each rule file names the publication its coefficients are taken from (`reference`).
Many rules were first published in older papers and later repeated, often with more
digits, in newer ones. The file `rules/credits.yml` names the first known publication of these rules:

```yaml
- rule: 'WV15/triangle/14-42'     # one file with this rule
  first: ['Dun85b']               # first publication(s) of this rule
  evidence: 'All coordinates are in the table of Dun85b'
```

- `first` is a list of bibtex keys from `references.bib`, because some rules were found
  independently in several papers. Without a credit, no older publication than `reference` is known.
- The credit holds for all files with the same rule. Two files contain the same rule if a symmetry of the domain maps one to
  the other, for any order of the points.
- Adding a credit only changes comments in generated code, never coefficients.
- The script `rules/duplicates.jl` finds the files with the same rule, and reports missing or wrong credits. It does not change any file:

  ```sh
  julia --project=rules rules/duplicates.jl          # check, --list prints all duplicates
  ```
- Generated code writes `Rule from: <first publication>` and `Coefficients from: <reference>`, or
  only `Source: <reference>` if no other first publication is known.
- `RuleRecord(record, rule; status="refined")` keeps the source and all other information when a
  changed rule is written again.

The terms of use of the rule data are described in
[Licensing and data provenance](#licensing-and-data-provenance).

## Optional: improve rule accuracy
A published rule has as many digits as were printed. If it is accurate to a few digits, `refine` computes it
to the full precision of the number type, e.g. `BigFloat` or `MultiFloats.Float64x4`. It runs a
Gauss–Newton iteration on the moment equations with the orbit positions and weights as
unknowns, and roughly doubles the number of correct digits per step:

```julia
using QuadAtlas

root = pkgdir(QuadAtlas)
record, rule = readRule(BigFloat, joinpath(root, "rules", "compact", "WV15", "triangle", "4-6.yml"))
result = refine(rule)
isConverged(result)                       # true
refined = result.rule                     # with weights
quadratureAccuracy(expand(refined))       # ~1e-76

record = RuleRecord(record, refined; status="refined", digits=64)
writeRule("4-6.yml", record, refined)
```

The result contains the status, the error before and after, and the largest change of the points and weights. Many
rules are not isolated: other rules with the same orbits are arbitrarily close. `refine` always takes the smallest
step, so the result stays close to the published rule. Points stay inside the domain, points on the boundary stay
on their facets, and the weights keep their sign.

For rules that are less accurate, `optimize` uses the solvers of
[NonlinearSolve.jl](https://github.com/SciML/NonlinearSolve.jl), which must be installed and loaded. It returns the same
type of result, but the rule can be a different one:

```julia
using QuadAtlas
using NonlinearSolve

root = pkgdir(QuadAtlas)
record, rule = readRule(BigFloat, joinpath(root, "rules", "compact", "WV15", "triangle", "4-6.yml"))
optimized = optimize(rule).rule
```

The script `rules/refine.jl` refines rule files in place, stores them with 64 digits and
sets the `status` to `refined`. With the environment in `rules/` it iterates in
`Float64x4` and finishes with a few steps in 320-bit `BigFloat` (set `REFINE_BITS` to
change it).

A file is only replaced if the result is still the same rule. The new numbers are written to a temporary file and
read again. Their error must be smaller, points and weights must not change by more than the rounding of the published
numbers, no weight changes its sign and no point moves to the boundary or outside. Published rules are only replaced with
`--replace-published`. All other files stay unchanged, and the reason is printed:

```sh
julia --project=rules -e 'using Pkg; Pkg.instantiate()'
julia --project=rules rules/refine.jl --dry-run rules/compact/WV15/triangle/9-19.yml   # changes no file
julia --project=rules rules/refine.jl --replace-published rules/compact/WV15/triangle/9-19.yml
```

Some published numbers are less accurate than their digits. `--error-factor=10` also allows a change of 10 times the error of
the file. For rules with prescribed points on the boundary, `--boundary-tol=1e-12` puts all points up to this distance on
the boundary, also if the file is accurate already. The `note` of the file contains the largest change.

Some publications list a fully symmetric rule as plain points. Refining such
a rule as a set of general points ends at some exact rule close to the rounded data, not
at the symmetric one. `rules/symmetrize.jl` therefore first rewrites a triangle rule in
the orbits S3, S21 and S111 if every point belongs to a complete orbit with equal weights
(rules that are not fully symmetric are left unchanged); refine it afterwards:

```sh
julia --project=rules rules/symmetrize.jl <file>.yml
julia --project=rules rules/refine.jl <file>.yml
```

All checks (`quadratureAccuracy`, `testQuadratureRule`, `getWeights`, `optimize`, `refine`)
use an orthonormal basis of all polynomials up to the rule's degree, so they are valid for
rules without full symmetry as well. The accuracy of an exact rule is a small multiple of the
precision of its number type, also for high degrees. The field
`verification` of the rule files contains this accuracy. The script `rules/validate.jl` checks
rule files:

```sh
julia --project=rules rules/validate.jl rules/compact/WV15
```

The accuracy of the rules with the most points takes long, about 20 minutes for all files. In the workflow on GitHub, they are only computed if their
file or the code of the package has changed, and once a week. With `--changed=main`, the script does the same.

## Licensing and data provenance
- **Code:** [MIT License](LICENSE). The DUNE template and the headers generated from it
  carry their own license notice.
- **Rule data:** the terms of the project's own rights in the rule data are being clarified. CC0 1.0 is
  intended. Rights of others in the sources are a separate question: the rules from `WV15` are under
  CC BY 4.0, those from `WHZ26` under the MIT License of their authors, and rules from sources without known terms of reuse are not included.
  [`LICENSE-DATA.md`](LICENSE-DATA.md) lists the terms by source, and [`rules/sources.yml`](rules/sources.yml) the material used and the
  decision for each source.

The repository follows the [REUSE specification](https://reuse.software): the terms of
each file are given in its header or in `REUSE.toml`. Check them with `reuse lint`.

If you use the rules in scientific work, please cite the original publication and the
source of the coefficients, see [Attribution of rules](#attribution-of-rules).

## Use of AI tools
The AI tools Claude (Anthropic) and Codex (OpenAI) were used in the development of this package, for code, tests,
documentation and the scripts that convert and check the rules.
