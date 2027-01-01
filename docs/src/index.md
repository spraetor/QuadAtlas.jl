```@meta
CurrentModule = QuadAtlas
```

# QuadAtlas

This julia package allows to transform compact quadrature rules, given in terms of symmetric orbits of points inside reference domains, like simplices and cubes, into full sets of quadrature points and weights. Additionally, the package provides utilities to improve the accuracy of given quadrature rules, by running an optimizer with high floating point accuracy, starting from the given set of points as initial condition.

## Main workflow for FE library developers
The primary goal is to support finite-element library developers who maintain stored quadrature rules:

1. read compact rules from `rules/compact/...`,
2. expand to full coordinates and weights,
3. transform coordinates/weights to the target reference-element convention,
4. generate library-specific code from a template.

The package includes a template for DUNE in `ext/dune.templ.hh`.

## Expand compact rules
A compact rule describes symmetric orbits and orbit parameters. Expansion yields explicit quadrature coordinates and weights.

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
Finite-element libraries may define different reference-element coordinates for the same topological domain. Use `transform` to map rules between conventions.

Example (to Dune triangle convention):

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

## Generate library-specific code from templates
The export-oriented generators are provided by an optional package extension. To activate
it, install and load the optional dependencies:

```julia
using Pkg
Pkg.add(url="https://github.com/spraetor/BibFormatter.jl")
Pkg.add("BibInternal")
Pkg.add("BibParser")
Pkg.add("OteraEngine")
```

Example (Dune):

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

## Optional: optimize rule accuracy
Published coefficients have a limited number of digits. `refine` computes them to the full precision of the number type:

```julia
using QuadAtlas

root = pkgdir(QuadAtlas)
record, rule = readRule(BigFloat, joinpath(root, "rules", "compact", "WV15", "triangle", "4-6.yml"))
result = refine(rule)
result.status   # :converged
refined = result.rule
```

For less accurate rules, `optimize` uses the solvers of NonlinearSolve.jl. It is available after `using NonlinearSolve`.
