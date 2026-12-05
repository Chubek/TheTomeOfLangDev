#!/bin/sh
# Compile and run the LibDSL appendix examples. Requires a C++20 compiler.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cxx=${CXX:-g++}
work=$(mktemp -d "${TMPDIR:-$root/build}/libdsl-examples.XXXXXX")
trap 'rm -rf "$work"' EXIT

status=0
for src in "$root"/libdsl/examples/*.cpp; do
    name=$(basename "$src" .cpp)
    exe="$work/$name"
    if ! "$cxx" -std=c++20 -Wall -Wextra -I "$root/LibDSL" \
            "$src" -o "$exe"; then
        echo "FAIL (compile): $name" >&2
        status=1
        continue
    fi
    if "$exe"; then
        echo "PASS: $name"
    else
        echo "FAIL (run): $name" >&2
        status=1
    fi
done

if [ "$status" -eq 0 ]; then
    echo "LibDSL examples: all passed"
fi
exit "$status"
