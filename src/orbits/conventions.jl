# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    WeightConvention

Defines how the weights of a compact rule are scaled. A compact rule stores one weight per
orbit. This is the weight of each single point of the orbit, not their sum, divided by a
constant factor that depends on the convention and on the domain.

Use [`decodeWeight`](@ref) and [`encodeWeight`](@ref) to convert between stored weights and
weights on the canonical reference element.
"""
abstract type WeightConvention end

"""
    LegacyCompactWeights()

The scaling of the weights in the rule files of version 1. The factors
are not consistent: on some domains the stored weights of all points sum up to one, on
others to the volume of the canonical reference element, and on prisms to neither.

| domain        | factor | volume | sum of the stored weights |
|:--------------|-------:|-------:|--------------------------:|
| point         |      1 |      1 |                         1 |
| line          |      1 |      2 |                         2 |
| triangle      |      2 |      2 |                         1 |
| quadrilateral |      1 |      4 |                         4 |
| tetrahedron   |    4/3 |    4/3 |                         1 |
| hexahedron    |      1 |      8 |                         8 |
| prism         |      2 |      4 |                         2 |
| pyramid       |      1 |    8/3 |                       8/3 |
"""
struct LegacyCompactWeights <: WeightConvention end

"""
    UnitMeasureWeights()

The scaling of the weights in compact rules and in the rule files since version 2: the weights
relative to the volume of the reference element. On every domain, the stored weights of all points
sum up to one. The factor is the volume of the canonical reference element.
"""
struct UnitMeasureWeights <: WeightConvention end

"""
    weightFactor(convention::WeightConvention, domain::AbstractDomain)

The exact factor, as a rational number, by which a stored weight is multiplied to get the
weight on the canonical reference element of `domain`.
"""
weightFactor(::LegacyCompactWeights, ::AbstractDomain) = 1//1
weightFactor(::LegacyCompactWeights, ::Union{Triangle,Prism}) = 2//1
weightFactor(::LegacyCompactWeights, ::Tetrahedron) = 4//3
weightFactor(::UnitMeasureWeights, Ω::AbstractDomain) = Rational{Int}(volume(ReferenceElement(Ω)))

"""
    decodeWeight(convention::WeightConvention, domain::AbstractDomain, w::Real)

Convert the stored weight `w` of an orbit to the weight of each of its points on the
canonical reference element of `domain`. This is the inverse of [`encodeWeight`](@ref).

# Example
```jldoctest
julia> using QuadAtlas: LegacyCompactWeights, decodeWeight

julia> decodeWeight(LegacyCompactWeights(), Triangle(), 0.25)
0.5
```
"""
function decodeWeight(convention::WeightConvention, domain::AbstractDomain, w::Real)
  f = weightFactor(convention, domain)
  return numerator(f) * w / denominator(f)
end

"""
    encodeWeight(convention::WeightConvention, domain::AbstractDomain, w::Real)

Convert the weight `w` of a point on the canonical reference element of `domain` to the
weight that is stored for its orbit. This is the inverse of [`decodeWeight`](@ref).
"""
function encodeWeight(convention::WeightConvention, domain::AbstractDomain, w::Real)
  f = weightFactor(convention, domain)
  return denominator(f) * w / numerator(f)
end

# The convention of the weights in the compact rule types.
const COMPACT_WEIGHTS = UnitMeasureWeights()

# Convert a stored weight from one convention to another. Without the detour over the weight on
# the reference element, nothing is rounded if both factors are equal.
function _convert_weight(from::WeightConvention, to::WeightConvention, domain::AbstractDomain, w::Real)
  f = weightFactor(from, domain) // weightFactor(to, domain)
  return isone(f) ? w : numerator(f) * w / denominator(f)
end
