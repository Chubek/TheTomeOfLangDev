# Using LibDSL — appendix companion

This directory holds the material for the book appendix *"Using LibDSL: A
Guide to Its Faculties"* (`../tome-libdsl.ltx`). The appendix is a **user
guide**: it documents how to include and call the header-only C++20 toolkit
`../LibDSL/LibDSL.hpp` and how to use each of its faculties. It is not a guide
to implementing such a toolkit.

- `PLAN.md` — the shared writing plan used to coordinate the four chapter
  authors: canonical API facts, LaTeX conventions, the 20-chapter outline,
  chapter filenames/labels, and ownership rules.
- `chapters/chapter-601.ltx` … `chapter-620.ltx` — the twenty chapter bodies.
  Each driver chapter heading, label, and `\input` lives in
  `../tome-libdsl.ltx`; a chapter file contains only `\section`-level content.
- `examples/` — small, compilable C++20 programs that accompany the worked
  examples in the text.

## Build a LibDSL program

LibDSL is header-only and needs only a C++20 compiler:

```sh
g++ -std=c++20 -I LibDSL libdsl/examples/01-first-dsl.cpp -o /tmp/01
/tmp/01
```

The umbrella header `../LibDSL/LibDSL.hpp` includes everything it needs
(including `<memory_resource>`), so a source file only writes
`#include "LibDSL.hpp"`. Optional hooks are compile-time defines such as
`LIBDSL_ENABLE_LUA` (Lua preprocessor hooks, link Lua), `LIBDSL_LIVE_POSIX`
(POSIX live faculties), and `LIBDSL_ISA_DIR` (instruction catalog location).

## Verify the examples

`libdsl/check.sh` compiles and runs every program in `examples/`, checking
each program's exit status. It needs `g++` (or `clang++`) with C++20 support:

```sh
make -C libdsl check     # or: sh libdsl/check.sh
```

Override the compiler with `CXX=clang++` if desired.

The examples are deliberately small and cover the core CRTP mixins, AST and
rewrite, enum reflection, expression templates, and custom literals. They use
the real, verified public API; where the header's top-of-file feature
reference contains illustrative sketches, the examples follow the in-code
documentation next to each feature definition instead.

## Primary sources (read-only, under `../LibDSL/`)

`LibDSL.hpp` (the header and its in-code API documentation),
`mull/README.md`, `mull/cli/README.md`, `mull/stdlib/README.md`,
`mull/mu3ac/README.md`, `instr/README.md`, and `rwbank/`. The appendix treats
these as the authoritative description of the library.
