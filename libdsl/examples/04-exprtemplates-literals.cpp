// LibDSL guide, chapters 8-9 companion: lazy expression templates and
// custom literal suffixes.
//
//   g++ -std=c++20 -I LibDSL libdsl/examples/04-exprtemplates-literals.cpp -o /tmp/04
//
// NOTE: ExprTemplates requires the derived type to expose expr_value(), and
// evaluates with Op{}(lhs, rhs) — it is scalar-valued here. The illustrative
// "vector elementwise" snippet in the header's top-of-file feature reference
// is a sketch; this is the form the implementation actually evaluates.
#include "LibDSL.hpp"
#include <iostream>

struct Scalar : dsl::DSL<Scalar, dsl::ExprTemplates>
{
  double val;
  explicit constexpr Scalar (double v) : val (v) {}
  constexpr double expr_value () const { return val; }
};

struct UnitsDSL : dsl::DSL<UnitsDSL, dsl::CustomLiterals>
{
  static constexpr auto literals = dsl::literal_set (
      dsl::lit<"_km"> ([] (long double v) { return v * 1000.0L; }),
      dsl::lit<"_m">  ([] (long double v) { return v; }));
};

int main ()
{
  Scalar a{3.0}, b{4.0}, c{2.0};
  double r = (a + b * c).eval ();              // 3 + 4*2 = 11
  long double d = UnitsDSL::parse_literal ("3.5_km");  // 3500.0

  std::cout << "expr=" << r << " km=" << static_cast<double> (d) << "\n";
  return (r == 11.0 && d == 3500.0L) ? 0 : 1;
}
