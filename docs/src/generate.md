```@meta
CurrentModule = QuadAtlas
```

# Generate code

Finite element libraries have tables of quadrature rules in their own source code. [`generate`](@ref) writes these tables from a selection of rules and a template.

## Install the optional packages
The generator is an extension of this package. It needs a template engine and packages for the bibliography:

```julia
using Pkg
Pkg.add(url="https://github.com/spraetor/BibFormatter.jl")
Pkg.add("BibInternal")
Pkg.add("BibParser")
Pkg.add("OteraEngine")
Pkg.add(url="https://github.com/spraetor/QuadAtlas.jl")
```

## Select and write the rules
The selection is a list of pairs `degree => rule` from [`selectRules`](@ref):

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

This creates one output file per domain of the rules in `dune/`, here `triangle.hh`. Combine the results of [`selectRules`](@ref) for several domains, or change them, before
they are written.

Every rule is verified (sum of weights and exactness for all polynomials up to the rule's
degree, see [`quadratureAccuracy`](@ref)), and again after the transformation to the target reference element.
The rounded numbers of the output are verified as well. Their largest error is given by the keyword `tol`,
by default `1e-8`. Choose it for the number type of your library and use enough digits (`precision`).
Rules that fail are skipped and listed in a summary with the measured error. With `strict=true`, failures
are errors and no file is written. A generated table returns a rule of at least the requested
degree, also for degree 0. The degree of the rule is given in the output (`delivered_order` in DUNE,
`degree` in Julia).

The comment of each rule has its properties, the first publication, and the source of the coefficients:

```cpp
case 5:
  // dim = 2, degree = 5, npoints = 7, quality = PI, symmetric = true, accuracy = 8.1e-64
  // Rule from: J. Radon. Zur mechanischen kubatur. ...
  // Coefficients from: J. N. Lyness and D. Jespersen. Moderate degree symmetric quadrature rules for the triangle. ...
```

## Change the selection
A selection can be changed before it is written. Each pair says which rule is used for a degree:

```julia
using QuadAtlas

atlas = RuleAtlas()
rules = [selectRules(atlas, Triangle(); degrees=1:10, quality=:PI, symmetric=true);
         selectRules(atlas, Prism(); degrees=1:10, quality=:PI)]
filter!(((degree, info),) -> degree != 3, rules)             # the next rule is used for degree 3
push!(rules, 3 => atlas["WV15/triangle/4-6"])                # or this one
```

## The rules for dune-geometry
The files in `generated/` are written by the script `generated/generate.jl` with the following policy:

```julia
using QuadAtlas

rules = selectRules(RuleAtlas(), Triangle(); degrees=1:50, quality=:PI, symmetric=true)
```

- Only rules with positive weights and all points strictly inside the element (quality `PI`)
  are considered. Every point must be inside by a margin of `1e-12` (see
  [`boundaryMargin`](@ref)): a rule with a point at distance `1e-17` from the boundary is a
  boundary rule up to the rounding of the published data.
- On simplices, squares and cubes the rules must be fully symmetric ([`isFullySymmetric`](@ref): invariant under all
  symmetries of the element), so that the result of a quadrature does not depend on
  the numbering of the vertices of an element. The comment of each generated rule has its properties.
- The files contain rules up to degree 50 on the triangle, 51 on the square and 21 in 3D (`HIGHEST_DEGREE`), to limit their size. The database
  has rules up to degree 84 on the triangle, 77 on the square, 45 on the cube, 40 on the tetrahedron, and 30 on prisms and pyramids.
- For each degree the rule with the fewest points is selected (see [`findRule`](@ref)).
- Among rules with the same number of points, a fully symmetric rule wins; then the
  oldest publication wins: the earliest
  year among the first publications in `rules/credits.yml`, falling back to the year of `reference`. For the same year, a file with the
  numbers of the first publication itself wins.
- Remaining ties are broken by the file path, so the output is deterministic.
- If a rule of higher degree needs at most as many points, it is used for the lower degree
  as well, e.g. the 14-point degree-5 rule on the tetrahedron
  also serves degree 4. The generated `switch` falls through to that rule.

## Write a template
There are templates for DUNE (`ext/dune.templ.hh`) and for Julia (`ext/julia.templ.jl`). A template for another library is a text file in the syntax of
[OteraEngine.jl](https://github.com/MommaWatasu/OteraEngine.jl). It is used once for each domain, with these variables:

- `domain`, `region`, `dim`: for example `Triangle`, `Simplex` and `2`
- `maxdegree`: the highest degree
- `rules`: a vector with the rule for each degree from 1, or `missing` if the next rule is used
- `date`: the current date

The fields of a rule are listed in the documentation of [`generate`](@ref). For example, this template writes a list of all rules:

```
{%- for (degree, rule) in enumerate(rules) %}
{%- if !ismissing(rule) %}
{{ domain }}, degree {{ degree }}: {{ rule["comment"] }}
{%- end %}
{%- end %}
```
