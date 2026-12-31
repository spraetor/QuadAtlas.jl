# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

using StaticArrays: SVector

@testset "Geometry" begin

  for Domain in Base.uniontypes(QuadAtlas.AllDomains)
    ref = ReferenceElement(Domain())

    coordVector = [SVector{length(c)+1,Float64}([c;0]) for c in ref.coordinates]
    geo = MultiLinearGeometry(ref, coordVector)

    λ = position(ref,1,0)
    @test geo(λ) ≈ [λ;0]
  end
end
@testset "MultiLinearGeometry maps corners to corners" begin
  for dom in (Quadrilateral(), Hexahedron(), Prism(), Pyramid(), Triangle(), Tetrahedron())
    ref = ReferenceElement(dom)
    d = dimension(dom)
    T = Float64
    # scaled and shifted corners
    target = [SVector{d,T}((c .+ 1) ./ 2) for c in coordinates(ref)]
    geo = MultiLinearGeometry(ref, target)
    for (c, t) in zip(coordinates(ref), target)
      @test geo(SVector{d,T}(c)) ≈ t
    end
  end
end
