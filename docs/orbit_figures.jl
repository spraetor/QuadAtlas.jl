# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# Draw the reference elements and the symmetry orbits as SVG files. The points are computed
# by the package, so the figures always show what is implemented.
#
#   julia --project=docs docs/orbit_figures.jl
#
# This is also run by `make.jl`. The files are included in `docs/src/orbits.md`.

using QuadAtlas
using Printf: @sprintf

const ORBIT_DOMAINS = (Point(), Line(), Triangle(), Quadrilateral(), Tetrahedron(), Hexahedron(), Prism(), Pyramid())

# The parameters of the orbits in the figures.
const FIGURE_PARAMETERS = Dict(
  Point() => (zero0=(),),
  Line() => (zero1=(), symm_r=(0.6,), plain=(0.4,)),
  Triangle() => (s3=(), s21=(0.18,), s111=(0.1,0.3), a3=(0.1,0.3), m12=(0.15,0.5), m13=(0.15,0.25),
    m23=(0.25,0.15), plain=(0.2,0.5)),
  Quadrilateral() => (zero2=(), d4_a0=(0.6,), d4_aa=(0.6,), d4_ab=(0.35,0.75), plain=(0.4,0.3)),
  Tetrahedron() => (s4=(), s31=(0.12,), s22=(0.08,), s211=(0.08,0.25), s1111=(0.04,0.13,0.27), plain=(0.2,0.4,0.15)),
  Hexahedron() => (zero3=(), symm_r00=(0.7,), symm_rrr=(0.6,), symm_rr0=(0.7,), symm_rs0=(0.35,0.8),
    symm_rrs=(0.35,0.8), symm_rst=(0.25,0.55,0.85), plain=(0.4,-0.3,0.5)),
  Prism() => (s3=(), s3_pm=(0.6,), s21=(0.15,), s21_pm=(0.15,0.6), s111=(0.08,0.3), s111_pm=(0.08,0.3,0.6),
    plain=(0.2,0.5,0.4)),
  Pyramid() => (zero2_z=(-0.2,), d4_a0_z=(0.45,-0.5), d4_aa_z=(0.45,-0.5), d4_ab_z=(0.25,0.55,-0.5),
    plain=(0.3,-0.2,-0.4)),
)

# The colors have enough contrast on the light and on the dark themes of the documentation.
const ELEMENT_COLOR = "#808080"
const ORBIT_COLOR = "#3b82c4"

domain_name(Ω) = lowercase(string(nameof(typeof(Ω))))
figure_name(Ω) = domain_name(Ω) * ".svg"
figure_name(Ω, kind::OrbitKind) = domain_name(Ω) * "-" * string(orbitName(kind)) * ".svg"

# --- Geometry: all points are embedded in three dimensions -------------------------------

_embed(x) = ntuple(i -> i <= length(x) ? Float64(x[i]) : 0.0, 3)
_dot(a, b) = sum(a .* b)
_cross(a, b) = (a[2]*b[3]-a[3]*b[2], a[3]*b[1]-a[1]*b[3], a[1]*b[2]-a[2]*b[1])
_unit(a) = a ./ sqrt(_dot(a, a))

# An orthographic view: the directions to the right, upwards, and towards the viewer.
struct View
  right::NTuple{3,Float64}
  up::NTuple{3,Float64}
  front::NTuple{3,Float64}
end

# The viewer looks from the direction `azimuth` (0 is the negative y-axis, positive values
# turn towards the x-axis) and from the height `elevation`, both in degrees.
function View(azimuth, elevation)
  right = (cosd(azimuth), sind(azimuth), 0.0)
  front = (sind(azimuth)*cosd(elevation), -cosd(azimuth)*cosd(elevation), sind(elevation))
  return View(right, _cross(front, right), front)
end

view(Ω) = dimension(Ω) <= 2 ? View(0, 90) : View(22, 20)
view(::Tetrahedron) = View(50, 22)

# The edges of the convex hull of `points`, as triples `(i, j, visible)`, and for each point
# whether it is on the side of the viewer. All points must be corners of the convex hull.
function hull(points, front; tol=1e-9)
  n = length(points)
  faces = Dict{Vector{Int},Bool}()  # corners => visible
  for i in 1:n, j in i+1:n, k in j+1:n
    ν = _cross(points[j] .- points[i], points[k] .- points[i])
    _dot(ν, ν) > tol^2 || continue
    ν = _unit(ν)
    d = [_dot(ν, p .- points[i]) for p in points]
    corners = findall(x -> abs(x) <= tol, d)
    length(corners) == n && return _polygon(points, ν), trues(n)
    all(<=(tol), d) && (faces[corners] = _dot(ν, front) > tol)
    all(>=(-tol), d) && (faces[corners] = _dot(ν, front) < -tol)
  end
  isempty(faces) && return [(i, i+1, true) for i in 1:n-1], trues(n)

  edges = Tuple{Int,Int,Bool}[]
  for i in 1:n, j in i+1:n
    adjacent = [visible for (corners, visible) in faces if i in corners && j in corners]
    length(adjacent) == 2 && push!(edges, (i, j, any(adjacent)))
  end
  return edges, [any(visible && i in corners for (corners, visible) in faces) for i in 1:n]
end

# The edges of a convex polygon in the plane with the normal vector `ν`.
function _polygon(points, ν)
  center = reduce((a, b) -> a .+ b, points) ./ length(points)
  e1 = _unit(points[1] .- center)
  e2 = _cross(ν, e1)
  order = sortperm([atan(_dot(p .- center, e2), _dot(p .- center, e1)) for p in points])
  return [(order[i], order[mod1(i+1, end)], true) for i in eachindex(order)]
end

# --- SVG ----------------------------------------------------------------------------------

# The number of pixels per unit length.
scale(Ω) = dimension(Ω) <= 2 ? 60.0 : 75.0
scale(::Tetrahedron) = 95.0

const PADDING = 16.0

_num(x) = (s = @sprintf("%.2f", x); s == "-0.00" ? "0.00" : s)

function _line(io, a, b, color, width; dashed=false)
  dash = dashed ? " stroke-dasharray=\"4 3\"" : ""
  println(io, "  <line x1=\"$(_num(a[1]))\" y1=\"$(_num(a[2]))\" x2=\"$(_num(b[1]))\" y2=\"$(_num(b[2]))\" ",
    "stroke=\"$color\" stroke-width=\"$width\" stroke-linecap=\"round\"$dash/>")
end

function _circle(io, a, color; filled=true)
  fill = filled ? color : "none"
  println(io, "  <circle cx=\"$(_num(a[1]))\" cy=\"$(_num(a[2]))\" r=\"3.5\" fill=\"$fill\" stroke=\"$color\" stroke-width=\"1.2\"/>")
end

_text(io, a, s) = println(io, "  <text x=\"$(_num(a[1]))\" y=\"$(_num(a[2]))\" fill=\"$ELEMENT_COLOR\" ",
  "font-family=\"sans-serif\" font-size=\"13\" text-anchor=\"middle\" dominant-baseline=\"central\">$s</text>")

# The direction in the middle of the largest angle between the given directions.
function _free_direction(directions)
  α = sort([atan(d[2], d[1]) for d in directions])
  gaps = [diff(α); α[1] + 2π - α[end]]
  i = argmax(gaps)
  return (cos(α[i] + gaps[i]/2), sin(α[i] + gaps[i]/2))
end

# Draw the reference element, and either the points of an orbit or the numbers of the vertices.
function draw(io::IO, Ω, title::AbstractString, orbit=nothing)
  v = view(Ω)
  vertices = [_embed(x) for x in coordinates(ReferenceElement(Ω))]
  numbered = isnothing(orbit) && dimension(Ω) > 0
  padding = numbered ? PADDING + 12 : PADDING

  plane(p) = (scale(Ω)*_dot(p, v.right), -scale(Ω)*_dot(p, v.up))
  corners = plane.(vertices)
  xmin, xmax = extrema(first, corners)
  ymin, ymax = extrema(last, corners)
  position(p) = plane(p) .- (xmin, ymin) .+ padding
  width, height = _num(xmax - xmin + 2padding), _num(ymax - ymin + 2padding)

  println(io, "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"$width\" height=\"$height\" viewBox=\"0 0 $width $height\" role=\"img\">")
  println(io, "  <title>$title</title>")
  edges, _ = hull(vertices, v.front)
  for (i, j, visible) in sort(edges; by=last)
    _line(io, position(vertices[i]), position(vertices[j]), ELEMENT_COLOR, visible ? 1.5 : 1.0; dashed=!visible)
  end
  if numbered
    for (i, p) in enumerate(vertices)
      neighbors = [i == j ? k : j for (j, k, _) in edges if i in (j, k)]
      directions = [position(vertices[j]) .- position(p) for j in neighbors]
      _text(io, position(p) .+ 13 .* _free_direction(directions), i)
    end
  elseif !isnothing(orbit)
    points = [_embed(x) for x in orbit]
    edges, visible = hull(points, v.front)
    for (i, j, vis) in sort(edges; by=last)
      _line(io, position(points[i]), position(points[j]), ORBIT_COLOR, 0.8; dashed=!vis)
    end
    for i in sort(eachindex(points); by=i -> _dot(points[i], v.front))
      _circle(io, position(points[i]), ORBIT_COLOR; filled=visible[i])
    end
  else
    _circle(io, position(vertices[1]), ELEMENT_COLOR)
  end
  println(io, "</svg>")
end

"""
    generate_orbit_figures(out_dir)

Write one SVG file for every reference element and every kind of orbit to `out_dir`.
"""
function generate_orbit_figures(out_dir::AbstractString)
  mkpath(out_dir)
  for Ω in ORBIT_DOMAINS
    open(io -> draw(io, Ω, "Reference $(domain_name(Ω))"), joinpath(out_dir, figure_name(Ω)), "w")
    for kind in orbitCatalog(Ω)
      params = FIGURE_PARAMETERS[Ω][orbitName(kind)]
      points = [cartesianCoordinates(Ω, ξ) for ξ in expand(Float64, kind, params)]
      title = "Orbit $(orbitName(kind)) in a $(domain_name(Ω))" *
        (isempty(params) ? "" : ", parameters $(join(params, ", "))")
      open(io -> draw(io, Ω, title, points), joinpath(out_dir, figure_name(Ω, kind)), "w")
    end
  end
end

if abspath(PROGRAM_FILE) == @__FILE__
  generate_orbit_figures(joinpath(@__DIR__, "src", "assets", "orbits"))
end
