// LibDSL guide, chapter 6-7 companion: value-type AST nodes and a rewrite
// rule applied to a fixpoint.
//
//   g++ -std=c++20 -I LibDSL libdsl/examples/02-ast-and-rewrite.cpp -o /tmp/02
#include "LibDSL.hpp"
#include <iostream>

int main ()
{
  // AST: string NTTP tags label leaves and inner nodes; dump() prints an
  // S-expression. Nodes are value types (copy/move, no small-tree heap).
  auto expr = dsl::node<"add"> (
      dsl::leaf<"num"> (1),
      dsl::leaf<"num"> (2));

  std::cout << expr.dump () << "\n";

  // Rewrite: a named rule matches by tag and transforms; apply reaches a
  // fixpoint. Here we remove "not" wrappers around a literal boolean-like
  // leaf by rewriting (not (not x)) -> x.
  auto rules = dsl::rewrite_set (
      dsl::rule<"double-not"> (
          [] (auto &t) {
            return t.tag () == "not"
                && t.child (0).tag () == "not";
          },
          [] (auto &t) { return t.child (0).child (0); }));

  auto tree = dsl::node<"not"> (
      dsl::node<"not"> (dsl::leaf<"num"> (7)));
  auto reduced = rules.apply (tree);

  std::cout << reduced.dump () << "\n";
  return (expr.dump () == "(add (num 1) (num 2))") ? 0 : 1;
}
