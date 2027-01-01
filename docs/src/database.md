```@meta
CurrentModule = QuadAtlas
```

# Work on the database

The rules are files in the directory `rules`. This page is for everyone who wants to add, improve or check them. The environments of the scripts need Julia 1.11 or later:

```sh
julia --project=rules -e 'using Pkg; Pkg.instantiate()'
```

## Files and directories
- `rules/compact/<source>/<domain>/<degree>-<points>.yml`: one file for each rule, see [File format](@ref)
- `rules/published`: the same rules with the numbers of their sources
- `rules/index.tsv`: the properties of all rules, used by [`RuleAtlas`](@ref)
- `rules/credits.yml`: the first publications, see [Credits](@ref)
- `rules/sources.yml`: the material and terms of each source, see [Source inventory](@ref)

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


## Write rule files
[`writeRule`](@ref) writes compact rules, and also rules with all points, for example on another reference element:

```julia
using QuadAtlas

root = pkgdir(QuadAtlas)   # the directory of the installed package
file = joinpath(root, "rules", "compact", "WV15", "triangle", "4-6.yml")
record, rule = readRule(BigFloat, file)
qr = expand(rule)

writeRule("4-6.yml", RuleRecord(record, qr), qr)   # a file with all points and weights
```

The file has as many digits as the original one, 33 in this case. So the rule must be read as `BigFloat`: `writeRule` throws an error if the numbers have less precision than the digits to
be written.

## Improve the accuracy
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


## Check the rules
All functions (`quadratureAccuracy`, `testQuadratureRule`, `getWeights`, `optimize`, `refine`)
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


These scripts check the whole database. They change no files:

```sh
julia --project=rules rules/duplicates.jl          # the same rule in several files, and missing credits
julia --project=rules rules/compare_published.jl   # the refined rules are still those of their sources
julia --project=rules rules/sources.jl             # the inventory of the sources
julia --project=rules rules/index.jl --check       # the index of the rules
```

## Add a rule
1. Add the publication to `references.bib`, and the source to `rules/sources.yml`. Only sources with the decision `allowed` or `allowed-with-conditions` can be in this
   repository.
2. Write the file with [`writeRule`](@ref). [`compact`](@ref) finds the symmetry orbits if the source has a list of points.
3. Put the numbers of the source into `rules/published`, and the refined rule into `rules/compact`.
4. Run `rules/duplicates.jl`. If the rule is already in the database, add the first publication to `rules/credits.yml`.
5. Update the index with `julia --project=rules rules/index.jl`, and the fingerprints of the tests with `julia --project=. test/golden/make_golden.jl`.
6. Run the checks above, and generate the files in `generated/` again.

## Rules in a release
A release has the files of this repository, the same as the installed package. For these files, the following is required:

- Each rule is from a source with the decision `allowed` or `allowed-with-conditions` in the [Source inventory](@ref). This holds for `rules/`, `generated/`
  and the data of the tests. Sources under review are in another repository.
- The conditions of a source are met: its copyright notice and license are in `LICENSE-DATA.md`.
- A rule with the status `broken` is never selected, unless you ask for this status.
- If a source must be removed, its rules are removed from all these places. Generated files name the source of each rule, so they can be found.

`rules/sources.jl` checks the first two points in the workflow. `rules/coverage.jl` lists the degrees that have no rule any more, or need more points. Compare
with the last release before a new one:

```sh
julia --project=rules rules/coverage.jl <tag of the last release> HEAD
```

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

