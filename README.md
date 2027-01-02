# QuadAtlas

[![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://spraetor.github.io/QuadAtlas.jl/stable/)
[![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://spraetor.github.io/QuadAtlas.jl/dev/)
[![Build Status](https://github.com/spraetor/QuadAtlas.jl/actions/workflows/CI.yml/badge.svg?branch=main)](https://github.com/spraetor/QuadAtlas.jl/actions/workflows/CI.yml?query=branch%3Amain)
[![Coverage](https://codecov.io/gh/spraetor/QuadAtlas.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/spraetor/QuadAtlas.jl)

Quadrature rules for finite elements, from many publications, in one database. QuadAtlas finds the best rule for your purpose, gives you its points and weights on
the reference element of your code, and writes tables of rules as source code, for example for [DUNE](https://www.dune-project.org).

- **Domains:** line, triangle, quadrilateral, tetrahedron, hexahedron, prism and pyramid
- **Search** by degree, number of points, positive weights, points inside, symmetry, accuracy and source
- **High precision:** most rules have 64 digits. Each rule is verified, and its first known publication is named

## Installation
`QuadAtlas` needs Julia 1.10 or later. It is not registered yet:

```julia
using Pkg
Pkg.add(url="https://github.com/spraetor/QuadAtlas.jl")
```

## Getting started

```julia
using QuadAtlas

atlas = RuleAtlas()                                 # all rules of the database
info = findRule(atlas, Triangle(), 5; quality=:PI)  # fewest points, positive weights, all points inside
record, rule = readRule(info)
qr = expand(rule, duneReferenceElement(Triangle())) # or any other reference element

qr.points, qr.weights
integrate(x -> x[1]^2 * x[2], qr)                   # 1/60
```

`findRules` lists all rules with given properties, and `selectRules` gives the best rule for each degree, for example to
[generate the tables](https://spraetor.github.io/QuadAtlas.jl/dev/generate/) of your library.

## Documentation
- [Tutorial](https://spraetor.github.io/QuadAtlas.jl/dev/tutorial/): find a rule, use it on an element, cite it
- [Generate code](https://spraetor.github.io/QuadAtlas.jl/dev/generate/) for a finite element library
- [Work on the database](https://spraetor.github.io/QuadAtlas.jl/dev/database/): refine, check and add rules
- [Overview of all rules](https://spraetor.github.io/QuadAtlas.jl/dev/rules/), the [file format](https://spraetor.github.io/QuadAtlas.jl/dev/format/) and the
  [symmetry orbits](https://spraetor.github.io/QuadAtlas.jl/dev/orbits/)
- [API reference](https://spraetor.github.io/QuadAtlas.jl/dev/api/)

## Licensing and data provenance
- **Code:** [MIT License](LICENSE). The DUNE template and the headers generated from it
  carry their own license notice.
- **Rule data:** the terms of the project's own rights in the rule data are being clarified. CC0 1.0 is
  intended. Rights of others in the sources are a separate question: the rules from `WV15` are under
  CC BY 4.0, those from `WHZ26` and `DW26` under the MIT License of their authors, and rules from sources without known terms of reuse are not included.
  [`LICENSE-DATA.md`](LICENSE-DATA.md) lists the terms by source, and [`rules/sources.yml`](rules/sources.yml) the material used and the
  decision for each source.

The repository follows the [REUSE specification](https://reuse.software): the terms of
each file are given in its header or in `REUSE.toml`. Check them with `reuse lint`.

If you use the rules in scientific work, please cite the original publication and the
source of the coefficients, see the [tutorial](https://spraetor.github.io/QuadAtlas.jl/dev/tutorial/#Cite-the-rule).

## Use of AI tools
The AI tools Claude (Anthropic) and Codex (OpenAI) were used in the development of this package, for code, tests,
documentation and the scripts that convert and check the rules.
