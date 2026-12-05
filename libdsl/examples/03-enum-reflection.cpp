// LibDSL guide, chapter 10 companion: static enum reflection (embedded
// magic_enum v0.9.8, re-exported into namespace dsl).
//
//   g++ -std=c++20 -I LibDSL libdsl/examples/03-enum-reflection.cpp -o /tmp/03
#include "LibDSL.hpp"
#include <iostream>

enum class Color { Red = -10, Green = 0, Blue = 10 };

int main ()
{
  // enum_name is constexpr; enum_values returns a std::array; enum_cast
  // returns std::optional<Color> and accepts a comparison flag.
  static_assert (dsl::enum_name (Color::Red) == "Red");
  auto values = dsl::enum_values<Color> ();
  auto blue   = dsl::enum_cast<Color> ("blue", dsl::case_insensitive);

  std::cout << "name=" << dsl::enum_name (Color::Blue)
            << " count=" << values.size ()
            << " cast=" << (blue ? static_cast<int> (*blue) : -999)
            << "\n";

  return (blue && *blue == Color::Blue && values.size () == 3) ? 0 : 1;
}
