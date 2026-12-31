// SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
// SPDX-License-Identifier: MIT

// Compile the generated DUNE headers and use every order of every domain. The parts of dune-geometry
// that the headers need are replaced by the minimal versions below, so this does not test DUNE itself.
// Usage: consumer, with the directory of the generated headers in the include path.
#include <array>
#include <cmath>
#include <cstdlib>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <vector>

#define DUNE_INCLUDING_IMPLEMENTATION
#define DUNE_THROW(E, m) do { std::ostringstream s; s << m; throw E(s.str()); } while (0)

namespace Dune
{
  struct QuadratureOrderOutOfRange : std::runtime_error { using std::runtime_error::runtime_error; };

  enum class GeometryType { vertex, line, triangle, quadrilateral, tetrahedron, hexahedron, prism, pyramid };
  inline std::ostream& operator<< (std::ostream& out, GeometryType t) { return out << int(t); }
  namespace GeometryTypes
  {
    constexpr auto vertex = GeometryType::vertex, point = vertex, line = GeometryType::line,
      triangle = GeometryType::triangle, quadrilateral = GeometryType::quadrilateral,
      tetrahedron = GeometryType::tetrahedron, hexahedron = GeometryType::hexahedron,
      prism = GeometryType::prism, pyramid = GeometryType::pyramid;
  }

  template<class ct, int dim>
  struct QuadraturePoint
  {
    using Vector = std::array<ct, dim>;
    Vector position;
    ct weight;
  };

  template<class ct, int dim>
  struct QuadratureRule : std::vector<QuadraturePoint<ct, dim>>
  {
    QuadratureRule (GeometryType t) : type_(t) {}
    GeometryType type () const { return type_; }
    int order () const { return delivered_order; }
    GeometryType type_;
    int delivered_order = -1;
  };

  template<class ct, int dim>
  struct QuadratureRuleFactory
  {
    template<class Rule>
    static QuadratureRule<ct, dim> rule (int p) { return Rule(p); }
  };
}

#include "point.hh"
#include "line.hh"
#include "triangle.hh"
#include "quadrilateral.hh"
#include "tetrahedron.hh"
#include "hexahedron.hh"
#include "prism.hh"
#include "pyramid.hh"

int errors = 0;

// The rules on the reference element with the given volume and integral of the first coordinate
template<class Rule, int dim>
void check (const char* name, double volume, double moment)
{
  using Factory = Dune::QuadratureRuleFactory<double, dim>;
  auto error = [&](int order, const char* text) { ++errors; std::cerr << name << ", order " << order << ": " << text << "\n"; };
  for (int order = 0; Rule::highest_order > 0 && order <= Rule::highest_order; ++order) {
    auto rule = Factory::template rule<Rule>(order);
    if (rule.empty()) error(order, "no points");
    if (rule.order() < order) error(order, "delivered order too small");
    double w = 0, x = 0;
    for (const auto& p : rule) { w += p.weight; x += p.weight * p.position[0]; }
    if (std::abs(w - volume) > 1e-13) error(order, "sum of the weights");
    if (rule.order() > 0 && std::abs(x - moment) > 1e-13) error(order, "integral of the first coordinate");
  }
  for (int order : {-1, Rule::highest_order + 1}) {
    try { Factory::template rule<Rule>(order); error(order, "no exception"); }
    catch (const Dune::QuadratureOrderOutOfRange&) {}
  }
  std::cout << name << " " << Rule::highest_order << "\n";
}

int main ()
{
  check<Dune::CubeQuadratureRule<double, 1>, 1>("line", 1., 1./2);
  check<Dune::SimplexQuadratureRule<double, 2>, 2>("triangle", 1./2, 1./6);
  check<Dune::CubeQuadratureRule<double, 2>, 2>("quadrilateral", 1., 1./2);
  check<Dune::SimplexQuadratureRule<double, 3>, 3>("tetrahedron", 1./6, 1./24);
  check<Dune::CubeQuadratureRule<double, 3>, 3>("hexahedron", 1., 1./2);
  check<Dune::PrismQuadratureRule<double, 3>, 3>("prism", 1./2, 1./6);
  check<Dune::PyramidQuadratureRule<double, 3>, 3>("pyramid", 1./3, 1./8);
  return errors == 0 ? 0 : 1;
}
