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


# Function which are available in the QuadAtlasExportExt
# extension, when BibFormatter, BibInternal, BibParser, and OteraEngine are
# loaded.
function default_chooser end
function generate end
function generate_rule_overview end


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

export AbstractCube, AbstractDomain, AbstractGeometry, AbstractSimplex, AffineGeometry, AffineMap,
  AbstractPolySet, CompactQuadratureRule,
  Hexahedron, JacobiPolySet, LegacyCompactWeights, Line,
  ModalPolySet, MonomialPolySet, MultiLinearGeometry, OrbitBlock, OrbitKind, Point, Prism, Pyramid, QuadratureRule,
  Quadrilateral, ReferenceElement, RefineResult, RuleAtlas, RuleFormatError, RuleInfo, RuleRecord, Tetrahedron, Triangle, UnitMeasureWeights, WeightConvention
export isFullySymmetric, barycentricCoordinates, boundaryMargin, boundaryTolerance, canonical, cartesianCoordinates, catalogName, compact, coordinates, ctype, decodeWeight, default_chooser, diagnostics, dimension, domain, domaintype, duneReferenceElement, eachorbit, efficiency, encodeWeight, expand, frameMap,
  detectSymmetryOrbits, facets, findRules, generate, generate_rule_overview, getCompactWeights, getOrbitWeights, getProperties, getQuality, getWeights, hasWeights, integrate, isConverged, isInside, isPositive, isPI,
  lebesgueConstant, legacyOrbitKinds, multiplicity, nparams, optimize, orbitCatalog, orbitCoordinates, orbitCoordinateType, orbitKind, orbitName, orbitParameters, orbitWeights, refine, position, quadratureAccuracy, readRule, region, ruleText, symmetryResidual, testQuadratureRule, testWeights, transform, validateRule,
  vertices, volume, volumeFactor, weightFactor, withoutWeights, withWeights, writeRule

end # end module QuadAtlas
