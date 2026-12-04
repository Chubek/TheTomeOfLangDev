# XenuSynth

XenuSynth is the book's block-oriented language workbench, written in
Crystal. A `.xns` file is a specification of a language: its syntax, abstract
syntax, static checks, semantics, evaluator, and code generator. The example in
`examples/TillyZ.xns` is the normative specimen used by the appendix.

The core knows how to find blocks, ask registered handlers to validate them,
assemble a frontend, and expose its service contract as JSON. It does not know
what a block *means*. New block kinds, analyses, and backends are added through
the SDK rather than by editing the reader, parser, or command-line driver.

## Build and check

From the book root:

```sh
make -C xenusynth
make -C xenusynth check
make -C xenusynth spec
```

`make check` validates the TillyZ specification, runs every reference case in
the specification, compares the evaluator with the textual bytecode VM, checks
the documented error codes, exercises the `coverage` extension block, and
builds a generated standalone frontend.

## Commands

```sh
xs=build/xenusynth/xenusynth

$xs check xenusynth/examples/TillyZ.xns
$xs check xenusynth/examples/TillyZ.xns --semantics=denotational
$xs describe --json

printf '%s' 'let x = 2; x + 3;' \
  | $xs run xenusynth/examples/TillyZ.xns
# 5

printf '%s' 'var n = 0; while (n < 3) { n = n + 1; } n;' \
  | $xs compile xenusynth/examples/TillyZ.xns > /tmp/tillyz.tbc
$xs execute /tmp/tillyz.tbc
# 3
```

`run` and `compile` read stdin unless `--source=TEXT` or
`--source-file=FILE` is supplied. `--semantics` accepts `denotational`,
`action`, `hoare`, or the full block name; requesting an absent formalism is an
error.

## Build an interoperable frontend

```sh
$xs build xenusynth/examples/TillyZ.xns --out build/xenusynth/tillyz
crystal build --release build/xenusynth/tillyz/tillyz.cr \
  -o build/xenusynth/tillyz/tillyz
printf '%s' 'let x = 2; x + 3;' | build/xenusynth/tillyz/tillyz run -
```

`build` writes two artifacts:

- `tillyz.xsm.json`: a normalized specification manifest. The schema is
  `xenusynth/spec@1`; each block carries its kind, name, body, and source range.
- `tillyz.cr`: a Crystal driver with the manifest embedded and a copy of the
  runtime under `src/`. The driver can be compiled without the original `.xns`
  file.

The manifest is the interoperability boundary. Another tool can read it, add
blocks, or generate a frontend in another language without parsing Crystal.

## Layout

```text
src/xenusynth/
  sdk.cr              SDK: Block, Spec, Context, handlers, registry
  reader.cr           .xns block framing and source locations
  meta/               meta-grammar, actions, absyn schema
  runtime/            generated lexer, parser, checker, evaluator, bytecode
  blocks/handlers.cr  built-in block handlers
  ext/coverage.cr     example SDK extension
  frontend.cr         validated parse/check/evaluate/compile service
  generated.cr        manifest-driven generated frontend
  cli.cr              command-line interface
```

## Add a block

A handler implements `XenuSynth::SDK::BlockHandler`:

```crystal
class MyHandler < XenuSynth::SDK::BlockHandler
  def kind : String
    "my-block"
  end

  def validate(block : XenuSynth::Block, spec : XenuSynth::Spec,
               ctx : XenuSynth::Context) : Nil
    ctx.error("E_MY_BLOCK", "message", block.span) unless block.body.includes?("ok")
  end
end

XenuSynth::SDK::Registry.register(MyHandler.new)
```

`src/xenusynth/ext/coverage.cr` is a complete example. It reads
`require Constructor` lines and checks them against the absyn schema. Add the
file to `api.cr` and register it in `Blocks.install_extensions!`; no core file
changes.

## Limits

The built-in runtime implements the active TillyZ profile from the specimen.
The declarative static-check, semantic-primitive, denotational, action, and
Hoare blocks are validated as contracts; the shared checker and evaluator are
the executable reference. The parser is recursive descent with memoization and
requires a non-left-recursive grammar. There is no host `eval`, filesystem
access, or foreign-function interface in the generated frontend.
