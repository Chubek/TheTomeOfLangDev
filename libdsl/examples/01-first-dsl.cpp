// LibDSL guide, chapter 1-5 companion: include the header, compose mixins,
// use pipe stages and composable predicates.
//
// Build (from the repository root):
//   g++ -std=c++20 -I LibDSL libdsl/examples/01-first-dsl.cpp -o /tmp/01
//   /tmp/01
#include "LibDSL.hpp"
#include <iostream>

struct MathDSL : dsl::DSL<MathDSL, dsl::Pipeline, dsl::Operators> {};

int main()
{
  MathDSL m;

  // Operators: &, |, ! compose predicates into validators.
  auto is_pos  = dsl::predicate ([](int x) { return x > 0; });
  auto is_even = dsl::predicate ([](int x) { return x % 2 == 0; });
  auto rule = is_pos & is_even;

  // Pipeline: operator| flows a wrapped value through transformations.
  auto r = m.wrap (10)
         | dsl::pipe ([](int x) { return x * 2; })
         | dsl::pipe ([](int x) { return x + 1; });

  std::cout << "pipeline=" << r
            << " rule(4)=" << (rule (4) ? 1 : 0)
            << " rule(-2)=" << (rule (-2) ? 1 : 0) << "\n";

  return (r == 21 && rule (4) && !rule (-2)) ? 0 : 1;
}
