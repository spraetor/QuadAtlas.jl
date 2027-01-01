```@meta
CurrentModule = QuadAtlas
```

# QuadAtlas

QuadAtlas is a database of quadrature rules for the reference elements of finite element methods, with functions to search, transform, verify and refine them, and to
write them as source code for a library.

```@example
using QuadAtlas
atlas = RuleAtlas()
findRule(atlas, Triangle(), 5; quality=:PI)
```

## Where to start
- You need **a rule for your computation**: read the [tutorial](tutorial.md).
- You maintain **the tables of a finite element library**: see [Generate code](generate.md).
- You want to **look at the rules**: the [overview](rules/index.md) has one table for each domain.
- You want to **add or improve rules**: see [Work on the database](database.md), the [file format](format.md) and the [symmetry orbits](orbits.md).
- All functions are in the [API reference](api.md).

## Terms
- A **compact rule** ([`CompactQuadratureRule`](@ref)) is a list of symmetry orbits. Each orbit has a few parameters and one weight. The weights are relative to
  the volume of the element: for a rule, the sum over all points is 1. This is the form in the database.
- A **rule** ([`QuadratureRule`](@ref)) has all points and weights on a certain reference element. The sum of its weights is the volume of this element.
  [`expand`](@ref) makes it from a compact rule.
- A **record** ([`RuleRecord`](@ref)) has the information of a rule file that is not part of the rule itself: its source, status, quality and accuracy.
- An **info** ([`RuleInfo`](@ref)) has the properties of a rule that are used in a search.
- The **degree** is the total degree on all domains: a rule of degree ``p`` integrates all polynomials ``x^a y^b z^c`` with ``a+b+c \le p`` exactly, also on
  squares and cubes.
- The **quality** has two letters. `P`: all weights are positive, `N`: some are not. `I`: all points are strictly inside of the element, `B`: some are on its
  boundary, `O`: some are outside. So `PI` rules have positive weights and only interior points.
