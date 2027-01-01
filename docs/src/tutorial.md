```@meta
CurrentModule = QuadAtlas
```

# Tutorial

This page goes from the search for a rule to an integral over an element of a mesh. All results on this page are computed when the documentation is built.

## Open the database

```@example tutorial
using QuadAtlas
atlas = RuleAtlas()
```

A [`RuleAtlas`](@ref) has the properties of all rules, but not their points and weights, so it is opened in a few milliseconds. `RuleAtlas(directory)` opens your
own collection of rule files.

## Find the best rule for a degree

[`findRule`](@ref) returns the rule with the fewest points that is exact for all polynomials up to a degree. For finite elements, you usually want positive weights and
points inside of the element, the quality `PI`:

```@example tutorial
info = findRule(atlas, Triangle(), 7; quality=:PI)
```

Without `quality`, rules with negative weights or points outside of the element are found as well:

```@example tutorial
findRule(atlas, Triangle(), 7)
```

The result has all properties of the rule:

```@example tutorial
info.npoints, info.symmetric, info.margin, info.accuracy, info.digits
```

If there is no rule, the result is `nothing`:

```@example tutorial
findRule(atlas, Triangle(), 1000) === nothing
```

The degree of the result can be higher than requested, if a rule of higher degree needs fewer points. Here, no rule of degree 4 has fewer points than this one of degree 5:

```@example tutorial
findRule(atlas, Tetrahedron(), 4; quality=:PI)
```

## Symmetric rules

The result of a symmetric rule does not change if the vertices of an element are numbered in another way. This is a good property for finite elements, where the
numbering is arbitrary. So `findRule` prefers symmetric rules, even if an asymmetric rule has fewer points:

```@example tutorial
findRule(atlas, Triangle(), 7; quality=:PI, symmetric=:any)
```

An asymmetric rule is exact for the same polynomials. For some degrees, there is no symmetric rule in the database. On the square, this is the case for degree 10:

```@example tutorial
findRule(atlas, Quadrilateral(), 10; quality=:PI)
```

With `symmetric=true`, the result is always symmetric, here with a higher degree and more points:

```@example tutorial
findRule(atlas, Quadrilateral(), 10; quality=:PI, symmetric=true)
```

The symmetry of rules on prisms and pyramids is not known yet, so `symmetric=true` is an error for them.

## One rule for each degree

[`selectRules`](@ref) calls `findRule` for several degrees. The result is a list of pairs:

```@example tutorial
selectRules(atlas, Tetrahedron(); degrees=1:8, quality=:PI, symmetric=true)
```

This is the input for the [code generator](generate.md).

## Search by other properties

[`findRules`](@ref) returns all rules with the given properties. For example, the rules of one publication, by its key in the [bibliography](bibliography.md):

```@example tutorial
findRules(atlas; reference="WV15", degree=5)
```

The keyword `filter` is a function for all other conditions, and `by` changes the order. These are the rules of degree 6 to 8 whose points have the largest distance to the boundary:

```@example tutorial
found = findRules(atlas, Triangle(); degree=6:8, by=:margin, filter=info -> info.npoints <= 16)
first(found, 3)
```

!!! note
    Within a degree, symmetric rules are first, also in the result of `findRules`. Use `symmetric=:any` or `by=:npoints` to sort by the number of points.

## Get the points and weights

[`readRule`](@ref) reads the file of a rule, and [`expand`](@ref) computes its points and weights:

```@example tutorial
record, rule = readRule(findRule(atlas, Triangle(), 2; quality=:PI))
qr = expand(rule)
qr.points
```

```@example tutorial
qr.weights
```

If you know which rule you want, use its identifier. It is the path of the file in the database:

```@example tutorial
record, rule = readRule(atlas, "WV15/triangle/5-7")
rule.degree, length(expand(rule))
```

## Use your reference element

Finite element codes use different reference elements. The one of this package is the triangle with the vertices ``(-1,-1)``, ``(1,-1)`` and ``(-1,1)``, and the cube ``[-1,1]^d``. Give the reference
element of your code to `expand`. The one of DUNE has the vertices ``(0,0)``, ``(1,0)``, ``(0,1)``:

```@example tutorial
qr = expand(rule, duneReferenceElement(Triangle()))
sum(qr.weights)   # the area of this triangle
```

Any other one is defined by its vertices, in the same order:

```@example tutorial
my_triangle = ReferenceElement(Triangle(), [[0.0, 1.0], [0.0, 0.0], [1.0, 0.0]])
expand(rule, my_triangle).points[1]
```

## Integrate over an element

[`integrate`](@ref) computes the integral over the reference element:

```@example tutorial
integrate(x -> x[1]^2 * x[2], qr) ≈ 1/60
```

For an element ``T`` of a mesh, map the points to ``T`` and multiply with the factor of the volume. This is an example for a triangle with an area of 3:

```@example tutorial
ref = duneReferenceElement(Triangle())
corners = [[1.0, 1.0], [3.0, 1.0], [2.0, 4.0]]
geometry = AffineGeometry(ref, corners)
factor = volumeFactor(geometry.map)

area = integrate(x -> factor, qr)
```

The integral of the coordinate ``x_1`` is the area times the coordinate of the center, ``3 \cdot 2``:

```@example tutorial
integrate(x -> geometry(x)[1] * factor, qr)
```

On a general quadrilateral or hexahedron, the map is not affine, see [`MultiLinearGeometry`](@ref). The factor then depends on the point, and the degree of the integrand is higher.

## Precision

`readRule` uses `Float64` by default. The files have more digits. Give another number type to get them:

```@example tutorial
record, rule = readRule(BigFloat, atlas, "WV15/triangle/5-7")
quadratureAccuracy(expand(rule))
```

Rules can be used with `Float32`, `Float64`, `BigFloat` and similar types, for example those of MultiFloats.jl. `Float16` is possible, but then points close to the boundary and nearly equal points
cannot be distinguished.

`readRule` keeps all digits of a file. All other functions compute with the precision of the number type, for `BigFloat` with the current one, by default 256 bits or 77 digits. Some
files have more digits. Call `setprecision(BigFloat, bits)` before all steps to keep them.

## Cite the rule

If you use a rule in scientific work, please cite its first publication, and the source of the numbers if this is another one:

```@example tutorial
info = findRule(atlas, Triangle(), 14; quality=:PI)
info.original, info.reference
```

These are keys of the [bibliography](bibliography.md) and of the file `references.bib`. An empty list means that no older publication than `reference` is known, see [Credits](@ref). The
page [overview](rules/index.md) shows them for all rules.
