```@meta
CurrentModule = QuadAtlas
```

# API reference

The [tutorial](tutorial.md) shows how the most important functions are used together.

```@contents
Pages = ["api.md"]
Depth = 2:2
```

## Search for rules

```@autodocs
Modules = [QuadAtlas]
Pages = ["rules/atlas.jl"]
```

## Rules

```@autodocs
Modules = [QuadAtlas]
Pages = ["quadraturerule.jl", "compactrule.jl", "integrate.jl", "rules/transform.jl", "weights.jl"]
```

## Rule files

```@autodocs
Modules = [QuadAtlas]
Pages = ["io/files.jl", "io/record.jl", "io/schema_v2.jl"]
```

## Properties and verification

```@autodocs
Modules = [QuadAtlas]
Pages = ["properties.jl", "diagnostics.jl", "test.jl", "checkinside.jl"]
```

## Domains, reference elements and geometries

```@autodocs
Modules = [QuadAtlas]
Pages = ["domain.jl", "referenceelement.jl", "domains/named_frames.jl", "domains/coordinates.jl", "domains/frames.jl", "geometry/geometry.jl"]
```

## Improve rules

```@autodocs
Modules = [QuadAtlas]
Pages = ["solve/refine.jl", "solve/optimize.jl"]
```

## Generate code and the overview

```@autodocs
Modules = [QuadAtlas]
Pages = ["export.jl", "overview.jl"]
```

## Kinds of orbits

```@autodocs
Modules = [QuadAtlas]
Pages = ["orbits/catalog.jl", "orbits/blocks.jl", "orbits/detection.jl"]
```

## Polynomial bases

```@autodocs
Modules = [QuadAtlas]
Pages = ["bases/interface.jl", "bases/modal.jl", "bases/monomials.jl", "bases/jacobi_legacy.jl"]
```

## Old formats and internal functions

Functions for rule files of version 1, and functions that are not exported. They can change without notice.

```@autodocs
Modules = [QuadAtlas]
Pages = ["orbits/conventions.jl", "orbits/legacy.jl", "solve/assembly.jl", "solve/problem.jl", "rules/matching.jl", "rules/credits.jl"]
```

## Index

```@index
```
