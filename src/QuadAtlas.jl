# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

module QuadAtlas

abstract type AbstractGeometry end
abstract type AbstractDomain end
abstract type AbstractSimplex <: AbstractDomain end
abstract type AbstractCube <: AbstractDomain end
abstract type AbstractPolySet end

_parse(::Type{<:AbstractString}, x::AbstractString) = x
_parse(::Type{T}, x::AbstractString) where T<:Number = Base.parse(T,x)
_parse(::Type{T}, x::Real) where T<:Number = T(x)

_transform(::Type{T}, x::AbstractArray) where {T} = map(xᵢ -> _transform(T,xᵢ), x)
_transform(::Type{T}, x::Real) where {T<:Real} = Base.convert(T,x)
_transform(::Type{A}, x::AbstractArray{S,N}) where {S<:Real, N, T<:Real, A<:AbstractArray{T,N}} = Base.convert(A,x)


include("domain.jl")
include("referenceelement.jl")
include("domains/named_frames.jl")
include("domains/frames.jl")
include("domains/coordinates.jl")
include("checkinside.jl")
include("orbits/catalog.jl")
include("orbits/blocks.jl")
include("orbits/conventions.jl")
include("orbits/legacy.jl")
include("orbits/detection.jl")
include("bases/interface.jl")
include("bases/jacobi_legacy.jl")
include("bases/modal.jl")
include("geometry/shapefunctions.jl")
include("bases/monomials.jl")
include("solve/assembly.jl")
include("geometry/geometry.jl")
include("quadraturerule.jl")
include("test.jl")
include("rules/transform.jl")
include("compactrule.jl")
include("weights.jl")
include("integrate.jl")
include("rules/matching.jl")
include("properties.jl")
include("diagnostics.jl")
include("solve/problem.jl")
include("solve/refine.jl")
include("solve/optimize.jl")
include("io/numbers.jl")
include("io/record.jl")
include("io/schema_v1.jl")
include("io/schema_v2.jl")
include("io/files.jl")
include("rules/credits.jl")
include("rules/atlas.jl")
include("overview.jl")
include("export.jl")

# search for rules
export RuleAtlas, RuleInfo, findRule, findRules, selectRules
# rules, and functions for both types of rules. `npoints` counts points, `norbits` counts orbits.
export CompactQuadratureRule, QuadratureRule
export ctype, degree, dimension, domain, domaintype, norbits, npoints
export compact, expand, getCompactWeights, getWeights, hasWeights, integrate, transform, withWeights, withoutWeights
# files of rules
export RuleFormatError, RuleRecord, readRule, ruleText, validateRule, writeRule
# properties and verification
export boundaryMargin, boundaryTolerance, diagnostics, efficiency, getProperties, getQuality, isFullySymmetric, isInside, isPI, isPositive,
  lebesgueConstant, quadratureAccuracy, symmetryResidual, testQuadratureRule, testWeights
# domains
export AbstractCube, AbstractDomain, AbstractSimplex
export Hexahedron, Line, Point, Prism, Pyramid, Quadrilateral, Tetrahedron, Triangle
# reference elements and geometries
export AffineGeometry, AffineMap, MultiLinearGeometry, ReferenceElement
export barycentricCoordinates, cartesianCoordinates, coordinates, duneReferenceElement, facets, frameMap, position, vertices, volume, volumeFactor
# symmetry orbits
export OrbitBlock, OrbitKind
export canonical, detectSymmetryOrbits, eachorbit, multiplicity, nparams, orbitCatalog, orbitKind, orbitName, orbitParameters, orbitWeights
# polynomial bases
export AbstractPolySet, ModalPolySet, MonomialPolySet
# improve rules
export RefineResult, isConverged, optimize, refine
# generate code and documentation
export generate, generate_rule_overview

end # end module QuadAtlas
