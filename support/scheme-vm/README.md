# A Scheme compiler for a virtual machine and C

The compiler uses s7 as its implementation language. It reads a small,
lexically scoped Scheme dialect, assembles and verifies stack bytecode, then
interprets it or lowers it to C11. The generated executable uses `runtime.h`
and does not link s7.

## Run

On Linux, use a C compiler, `make`, and an s7 source checkout containing
`s7.c` and `s7.h`. The default path is `../../S7` from this directory.
The example was tested with [Conservatory/S7 at `84c9c62`](https://github.com/Conservatory/S7/tree/84c9c62);
use `make S7_DIR=/path/to/s7` to select an existing checkout elsewhere.

Run the following from `support/scheme-vm` (the runner loads the Scheme
implementation from its working directory):

```sh
make
build/scheme-vm run examples/counter.scm
build/scheme-vm dump examples/counter.scm
build/scheme-vm emit-c examples/counter.scm > build/counter.c
cc -std=c11 -I. build/counter.c -o build/counter
build/counter
make check
```

The VM and the generated executable each print `42` for the example.
`dump` prints function IDs, their arities and capture counts, and each
instruction's incoming operand-stack height. `make check` builds each C
fixture with strict warnings and checks both targets against expected output
or expected diagnostics.

## Implementation map

| File | Role |
|---|---|
| `runner.c`, `tool.scm` | Embed s7, load the implementation, and route the CLI modes. |
| `compiler.scm` | Validate guest forms, resolve names, and lower to symbolic instructions. |
| `bytecode.scm` | Resolve branch targets and verify control flow, lexical slots, and stack heights. |
| `vm.scm` | Execute the verified program with explicit continuations. |
| `emit-c.scm`, `runtime.h` | Lower instructions into C assignments and branches; implement guest values, closures, calls, and a tail-call trampoline. |
| `chapters/` | The six chapters included by `tome-scheme-vm.ltx`. |

This guest dialect has signed 32-bit wrapping arithmetic, Booleans, immutable
lexical bindings, fixed-arity first-class procedures (up to 16 arguments), and
proper tail calls. Calls evaluate the operator and arguments left to right.
The C runtime retains closures until process exit.
