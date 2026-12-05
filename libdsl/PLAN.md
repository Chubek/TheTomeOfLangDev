# LibDSL appendix — shared plan (read fully before writing)

## 1. What this appendix is

A **user guide** for `LibDSL`: how to *use* the library and all of its
faculties. It is **not** a guide to building/implementing a DSL toolkit, nor
"how to make a library like LibDSL". Write from the point of view of an
application programmer who includes the header and calls its API. For every
faculty cover: what it is for, the public API/handles, how to call it,
configuration and compile-time switches, realistic worked examples, limits,
gotchas, and troubleshooting. Do **not** explain how CRTP mixins are
implemented internally, do not design a new mixin library, and do not present
it as a construction tutorial.

## 2. Canonical facts (use these exactly; verify fine details in the real sources)

- Header-only, C++20 (concepts, NTTPs, constexpr lambdas), **zero external
  dependencies**. One umbrella header `LibDSL.hpp` living in `LibDSL/`.
  Users write `#include "LibDSL.hpp"`; no linking, no build step. Included
  code is `magic_enum` v0.9.8 (embedded, MIT).
- Everything public is in namespace `dsl`. Sub-namespaces seen in the header:
  `dsl::isa`, `dsl::live`, `dsl::terminal` (`.terminfo`, `.styled`/TTyPack),
  `dsl::escape` (`.control`, `.csi`, `.sgr`, `.osc`, `.dcs`, `.extensions`),
  `dsl::cli`, `dsl::repl`, `dsl::synth`, `dsl::mull`, `mull`, plus internal
  `*_detail` namespaces (`sexpr_detail`, `visitor_detail`,
  `byte_regex_detail`, `preprocess_detail`, `peg_detail`, `script_detail`,
  `specification_detail`, `attribute_detail`, ...).
- The core extension idiom is CRTP:
  `struct MyDSL : dsl::DSL<MyDSL, Feature1, Feature2, ...> { ... };`.
  `dsl::DSL<Derived, Features...>` inherits each feature's `Mixin<Derived>`
  and exposes `self()`. Features are orthogonal.
- Recommended usage: a thin wrapper header (e.g. `mydsl.hpp`) includes
  `LibDSL.hpp` and defines the user's DSL; end users include only the wrapper,
  never `LibDSL.hpp` directly.
- Compile with `g++ -std=c++20 ...` (or any C++20 compiler). Optional hooks:
  define `LIBDSL_ENABLE_LUA` and link Lua to enable the preprocessor's Lua
  hooks; `LIBDSL_LIVE_POSIX` gates the POSIX live faculties; `LIBDSL_ISA_DIR`
  points at instruction catalogs.
- The 13 CRTP feature tags (forward-declared in the header): `Pipeline`,
  `Operators`, `PatternMatch`, `AST`, `Rewrite`, `ExprTemplates`,
  `CustomLiterals`, `Memoization`, `LazyFeature`, `Monadic`, `ResultFeature`,
  `CombinatorParser`, `TaskPipeline`. Helper handles/values: `dsl::pipe`,
  `dsl::predicate`, `dsl::leaf<Tag>`, `dsl::node<Tag>` (+ `.dump()`),
  `dsl::match` / `dsl::when<...>` / `dsl::otherwise`, `dsl::pattern<"...">`,
  `dsl::rewrite_set` / `dsl::rule<"...">` (+ `.apply`), `dsl::literal_set` /
  `dsl::lit<"_km">` / `parse_literal`, `dsl::memoize`, `dsl::Lazy`,
  `dsl::Maybe`, `dsl::Result<T,E>` (from_ok/from_err, map/flat_map...),
  `dsl::parser`, `dsl::ParsecInput`, `dsl::ExpectedResult`, `dsl::Task`,
  `dsl::TaskState`, `dsl::run`.
- Standalone faculties / subsystems (verify names in the header before use):
  `EnumReflection` / `dsl::enum_reflection` (magic_enum: `enum_name`,
  `enum_cast`, `enum_values`, flags, containers, `customize`, ranges
  `[-128,127]`, stream operators, `dsl::case_insensitive`, constexpr
  dispatch); `SExpr` + `EqualitySaturation` / `EGraph` (`dsl::sexpr_rule`,
  `graph.saturate`, extraction); `Serialization` / `AbstractIO`
  (`SerializerBackend` concept, `dsl::Serializer`, byte-I/O codecs);
  `Visitors` (`dsl::ASTVisitor`, `dsl::VisitorCase`, schema-derived dispatch);
  `StaticRegularExpressions` (`dsl::StaticRegex<"...">`, byte streams);
  `Preprocessor` (macros, includes, conditionals, optional Lua hooks);
  `ContextFreeGrammar` / `dsl::CFG` (explicit productions, user-facing
  recognition/AST via `dsl::CFG::parse`, an Earley-style chart parser; the
  dedicated `Earley`/`GrammarIndex` chart types are internal
  `dsl::live::syntax_detail` implementation details, not a public
  `dsl::Earley`);
  `Graphs`/`Terms` (directed multigraph, `to_dot` DOT output, `dsl::Term`,
  `dsl::unify_terms`, `TermRewriting` / `GraphReduction`); `Terminfo`
  (`dsl::terminal::terminfo`) / `GlobalEscapeCodes` and live styled/Unicode
  output; `OptParser` (`from_sexpr`, `from_text`, `dsl::cli`) and `REPL`
  (`dsl::repl`); `LanguageSynthesizer` (`dsl::synth`: specifications,
  attributes, executable semantics); the `live` faculties and the
  `libdsl-script` v1 protocol (POSIX subprocess scripting; transports
  `environment`, `pipes`, `shared_memory`, `streams`; env vars
  `LIBDSL_SCRIPT_*`); `MuLL` (`mull::Runtime`, `mull::Value`, host services
  `G`, `LoadLib`, packages, ~35 stdlib packages, `MuLL` CLI, Mu3AC x86-64
  native backend, `rwbank` graph rewrites); and `dsl::isa` instruction
  catalogs (`load("amd64")`, `selectOperation`, `selectInstructions`,
  `.isa` files for amd64/arm64/rv64/wasm).

### Primary sources to verify against (all under `LibDSL/`, read-only)
- `LibDSL/LibDSL.hpp` — the header; its top 0–376 lines are the feature
  reference and full examples. Faculty definitions follow (grep for
  `struct`/`class` and `namespace`).
- `LibDSL/mull/README.md` — MuLL language, embedding, syntax, stdlib, limits,
  graph reduction.
- `LibDSL/mull/cli/README.md` — the `MuLL` CLI, `--emit`, backends, linking.
- `LibDSL/mull/stdlib/README.md` — the expanded stdlib package catalogue.
- `LibDSL/mull/mu3ac/README.md` — Mu3AC / native ABI.
- `LibDSL/instr/README.md` — ISA catalogs, loading, e-graph instruction
  selection.
- `LibDSL/rwbank/` — S-expression rewrite banks.

## 3. Book / LaTeX conventions (must follow)

- A chapter file contains only `\section{...}` content (and optional
  `\subsection{...}`), prose, code, figures, and tables. It must **NOT**
  contain `\chapter`, `\part`, `\appendix`, `\label`, `\input`,
  `\begin{document}`, or any preamble. The driver `tome-libdsl.ltx` owns every
  `\chapter{Title}\label{...}` and its `\input{...}`.
- Use `verbatim` for C++ code and wire formats; use `\texttt{...}` (or
  `\verb|...|`) for inline identifiers; `tabular` with `\hline` for API
  tables; `\Cref{}`/`\cref{}` for cross-references. Available TikZ diagram
  styles (as in the rest of the book): `\begin{tikzpicture}[tome diagram]`
  with nodes `tome box`, `tome box dark`, `tome box accent` and edges
  `tome arrow`. `\path{...}` is available for file paths.
- Escape LaTeX specials in prose: `_`, `%`, `#`, `&`, `{`, `}`, `~`, `^`.
  Prefer plain ASCII. Keep one blank line between paragraphs.
- Target **>= 120 nonblank lines** per chapter: substantive exposition, at
  least two worked examples with real `dsl::`/`mull::` identifiers, one table
  or structured comparison, and a short "limits / gotchas" section.
- Each chapter stands alone; it may cross-reference other appendix chapters
  with `\Cref{app:libdsl-XXX}` (labels listed below) and a few real book
  chapters such as `\Cref{ch:futamura}`, `\Cref{ch:equality-saturation}`,
  `\Cref{ch:glr-gll}`, `\Cref{ch:cfg}`, `\Cref{ch:synthesis}`,
  `\Cref{ch:instruction-selection}`, `\Cref{ch:multi-level-ir}`,
  `\Cref{ch:dsl-internal}`, `\Cref{ch:dsl-discipline}`,
  `\Cref{ch:dsl-metaprogramming}`, `\Cref{ch:dsl-functional}`,
  `\Cref{ch:parser-combinators}` where genuinely relevant.
  Do not invent book chapter labels that aren't in this list.

## 4. File ownership rules

- Create **only** your five assigned files under `libdsl/chapters/`, named
  exactly `chapter-NNN.ltx` with the numbers in your assignment below.
- Do **NOT** create or edit: the main `.ltx`, `Makefile`, `*.cls`,
  `tome-libdsl.ltx`, this `PLAN.md`, any other worker's chapter files, or
  anything under `LibDSL/` (that is pre-existing user source: read it, never
  modify it). The parent owns the driver, integration, and build.
- If you want a runnable example to accompany prose, keep it inside the
  chapter as a `verbatim` block; do not add standalone build files.

## 5. Chapter plan (20 chapters)

Appendix letters are assigned automatically at build time by the book's
global `\AlphAlph` numbering (configured in the main file). Do **not**
hard-code specific appendix letters in your prose; cross-reference by the
labels in section 6 instead.

| # | file | title | label | owner | scope |
|---|------|-------|-------|-------|-------|
| 601 | chapter-601.ltx | What LibDSL Is and How to Include It | `app:libdsl-intro` | W1 | Orientation; header-only/C++20/no deps; umbrella header and wrapper-header pattern; the two-layer API (CRTP mixins + standalone subsystems); compile command and switches; how to read these docs; a first tiny complete DSL. |
| 602 | chapter-602.ltx | Composing Feature Mixins | `app:libdsl-mixins` | W1 | `dsl::DSL<Derived, Features...>`, `self()`, the 13 mixin tags as a catalogue, orthogonality, adding your own methods to the derived class, choosing a feature set, common compile errors. |
| 603 | chapter-603.ltx | Pipelines and Predicate Operators | `app:libdsl-pipeline` | W1 | `Pipeline` (`operator|`, `dsl::pipe`, `wrap`); `Operators` (`dsl::predicate`, `&`, `|`, `!`); building validators and transformation chains; worked filter/validate example. |
| 604 | chapter-604.ltx | Compile-Time Pattern Matching | `app:libdsl-pattern` | W1 | `PatternMatch`: `match`/`when<K>`/`otherwise`, `pattern<"...">` NTTP string patterns, enum-keyed dispatch, a state-machine example, constexpr/zero-overhead notes. |
| 605 | chapter-605.ltx | Values, Errors, and Deferred Computation | `app:libdsl-values` | W1 | `Lazy`, `Maybe`/Monadic (`map`/`flat_map`/`filter`/`or_else`), `Result<T,E>` (`from_ok`/`from_err`/`map`), `Memoization` (`memoize`); combining them; when to use each. |
| 606 | chapter-606.ltx | Building Value-Type ASTs | `app:libdsl-ast` | W2 | `AST`: `leaf<"tag">`, `node<"op">`, `.dump()` S-expression output, value semantics/copy/move, tag()/child() access, traversing a tree. |
| 607 | chapter-607.ltx | Rewrite Rules and Fixpoints | `app:libdsl-rewrite` | W2 | `Rewrite`: `rewrite_set`, `rule<"name">(predicate, transformer)`, `.apply` to a fixpoint, matching by tag, a double-negation/algebra simplification, termination and ordering. |
| 608 | chapter-608.ltx | Expression Templates and Fused Evaluation | `app:libdsl-expr` | W2 | `ExprTemplates`: lazy operator trees, `.eval()` single fused pass, vector example (`a + b * c`), when it pays off, interaction with `AST`. |
| 609 | chapter-609.ltx | Custom Literals and UDLs | `app:libdsl-literals` | W2 | `CustomLiterals`: `literal_set`, `lit<"_km">`, `parse_literal` runtime scan; native `operator""` in an inline namespace; a units DSL; compile-time vs runtime literal resolution. |
| 610 | chapter-610.ltx | Enum Reflection | `app:libdsl-enum` | W2 | `EnumReflection`/magic_enum: `enum_name`, `enum_cast`, `enum_values`, flags, enum-indexed containers, stream operators, `customize`, range config `[-128,127]`, `case_insensitive`, constexpr dispatch. |
| 611 | chapter-611.ltx | S-Expressions and Equality Saturation | `app:libdsl-sexpr` | W3 | `SExpr` (atoms/lists, parse/print), `sexpr_rule`, `EGraph`, `graph.add`/`saturate`, equivalence rules, extraction, relation to `\Cref{ch:equality-saturation}`. |
| 612 | chapter-612.ltx | Serialization and Abstract I/O | `app:libdsl-io` | W3 | `Serialization`, `AbstractIO`, `SerializerBackend` concept, `dsl::Serializer`, defining a codec/backend, byte-I/O protocols, error/stream handling. |
| 613 | chapter-613.ltx | Schema-Derived Visitors and Static Regular Expressions | `app:libdsl-visitors` | W3 | `Visitors` (`ASTVisitor`, `VisitorCase`, schema-derived dispatch) and `StaticRegularExpressions` (`StaticRegex<"...">`, `prefix`, byte/binary streams); validating byte protocols. |
| 614 | chapter-614.ltx | Combinator Parsing, Task Pipelines, and Preprocessing | `app:libdsl-parsing` | W3 | `CombinatorParser` (`parser`, `ParsecInput`, `ExpectedResult`, `| & * optional`), `TaskPipeline`/`Task`/`TaskState`/`run`, `Preprocessor` (macros, includes, conditionals, optional `LIBDSL_ENABLE_LUA` hooks). |
| 615 | chapter-615.ltx | Context-Free Grammars, Graphs, Terms, and Unification | `app:libdsl-grammars` | W3 | `ContextFreeGrammar` / `dsl::CFG` with user-facing `dsl::CFG::parse` (Earley-style chart recognition/AST; no public `dsl::Earley`), directed multigraph `to_dot` (DOT), `Term` and `unify_terms`, `TermRewriting`/`GraphReduction` bounded reduction; relate to `\Cref{ch:cfg}`, `\Cref{ch:glr-gll}`. |
| 616 | chapter-616.ltx | Terminal Capabilities and Styled Output | `app:libdsl-terminal` | W4 | `Terminfo` (`dsl::terminal::terminfo`), `GlobalEscapeCodes`, `dsl::escape` families (`csi`, `sgr`, `osc`, ...), live styled/Unicode text (TTyPack-derived), ANSI colour, capability lookups. |
| 617 | chapter-617.ltx | Command Schemas, the REPL, and the Language Synthesizer | `app:libdsl-cli` | W4 | `OptParser` (`from_sexpr`/`from_text`, command schemas, `dsl::cli`), `REPL` (`dsl::repl`, interactive analysis/editing), `LanguageSynthesizer` (`dsl::synth`: specifications, attributes, executable semantics); relate to `\Cref{ch:synthesis}`. |
| 618 | chapter-618.ltx | Live Scripting and the libdsl-script Protocol | `app:libdsl-script` | W4 | `live` faculties, POSIX subprocess scripting, the `libdsl-script` v1 wire format, transports (`environment`, `pipes`, `shared_memory`, `streams`), `LIBDSL_SCRIPT_*` env vars, output budgets, error/diagnostic responses, `LIBDSL_LIVE_POSIX`. |
| 619 | chapter-619.ltx | MuLL: Embedding, Syntax, and the Standard Library | `app:libdsl-mull` | W4 | `mull::Runtime` (`run`/`parse`/`compile`/`runFile`/`define`/`get`), `mull::Value`, host services `G` (`LoadLib`, `Native`, `GetStdout`, ...), `LoadLib`/packages, discovery roots, the 5 native + ~30 portable stdlib packages, MuLL language syntax, budgets/limits/lifetime, graph reduction via `rwbank`. |
| 620 | chapter-620.ltx | MuLL Toolchain and ISA Catalogs | `app:libdsl-isa` | W4 | The `MuLL` CLI (`--emit` = ast/graph/mu3ac/asm/obj/exe, `--check`, `-p`, backends), Mu3AC x86-64 native backend and ABI, `dsl::isa::load`/`selectOperation`/`.isa` catalogs (amd64/arm64/rv64/wasm), `selectInstructions` from an e-graph; relate to `\Cref{ch:instruction-selection}`. |

## 6. Shared labels you may `\Cref` (all 20)

`app:libdsl-intro`, `app:libdsl-mixins`, `app:libdsl-pipeline`,
`app:libdsl-pattern`, `app:libdsl-values`, `app:libdsl-ast`,
`app:libdsl-rewrite`, `app:libdsl-expr`, `app:libdsl-literals`,
`app:libdsl-enum`, `app:libdsl-sexpr`, `app:libdsl-io`,
`app:libdsl-visitors`, `app:libdsl-parsing`, `app:libdsl-grammars`,
`app:libdsl-terminal`, `app:libdsl-cli`, `app:libdsl-script`,
`app:libdsl-mull`, `app:libdsl-isa`.

## 7. Consistency checklist before finishing

- Identifiers/names match the header (`dsl::` prefix, `mull::` for MuLL,
  `dsl::isa` for catalogs). Do not invent public API names; if a helper name
  is uncertain, verify in the header or describe behaviour in prose.
- Every code block uses C++20 and includes the header or the wrapper.
- Tone is user-facing ("to do X, call Y"), not implementer-facing.
- No two chapters in your set duplicate the same faculty's main exposition.
- Run a quick check that braces are balanced and no `\chapter`/`\label` leaked
  into a chapter file.
