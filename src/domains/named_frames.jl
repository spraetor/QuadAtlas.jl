# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using StaticArrays: SVector

"""
    duneReferenceElement(domain::AbstractDomain)

The reference element of the DUNE library: simplices and cubes in ``[0,1]^d``, where the first vertex is
the origin. The vertices and facets are numbered as in DUNE.
"""
function duneReferenceElement(::Point)
  ReferenceElement(Point, [SVector{0,Int}()], Vector{Int}[], 1)
end

function duneReferenceElement(::Line)
  ReferenceElement(Line, SVector{1,Int}[[0], [1]], [[1], [2]], 1)
end

function duneReferenceElement(::Triangle)
  ReferenceElement(Triangle, SVector{2,Int}[[0,0], [1,0], [0,1]],
    [[1,2], [1,3], [2,3]], 1//2)
end

function duneReferenceElement(::Quadrilateral)
  ReferenceElement(Quadrilateral, SVector{2,Int}[[0,0], [1,0], [0,1], [1,1]],
    [[1,3], [2,4], [1,2], [3,4]], 1)
end

function duneReferenceElement(::Tetrahedron)
  ReferenceElement(Tetrahedron, SVector{3,Int}[[0,0,0], [1,0,0], [0,1,0], [0,0,1]],
    [[1,2,3], [1,2,4], [1,3,4], [2,3,4]], 1//6)
end

function duneReferenceElement(::Hexahedron)
  ReferenceElement(Hexahedron, SVector{3,Int}[[0,0,0], [1,0,0], [0,1,0], [1,1,0], [0,0,1], [1,0,1], [0,1,1], [1,1,1]],
    [[1,3,5,7], [2,4,6,8], [1,2,5,6], [3,4,7,8], [1,2,3,4], [5,6,7,8]], 1)
end

function duneReferenceElement(::Prism)
  ReferenceElement(Prism, SVector{3,Int}[[0,0,0], [1,0,0], [0,1,0], [0,0,1], [1,0,1], [0,1,1]],
    [[1,2,4,5], [1,3,4,6], [2,3,5,6], [1,2,3], [4,5,6]], 1//2)
end

function duneReferenceElement(::Pyramid)
  ReferenceElement(Pyramid, SVector{3,Int}[[0,0,0], [1,0,0], [0,1,0], [1,1,0], [0,0,1]],
    [[1,2,3,4], [1,3,5], [2,4,5], [1,2,5], [3,4,5]], 1//3)
end

# The names of reference elements in files with expanded rules. The first one is the default. On a point
# all of them are the same.
const FRAMES = ("FEQR" => ReferenceElement, "DUNE" => duneReferenceElement)

# The name of the frame with the same vertices as `ref`, or `nothing`
function _frame_name(ref::ReferenceElement)
  for (name, element) in FRAMES
    coordinates(element(domain(ref))) == coordinates(ref) && return name
  end
  return nothing
end

_frame_element(name::AbstractString, Ω::AbstractDomain) = Dict(FRAMES...)[name](Ω)
