#!/bin/sh
set -eu

BIN=${BIN:-build/xenusynth/xenusynth}
SPEC=xenusynth/examples/TillyZ.xns
work=build/xenusynth/check.$$
mkdir -p "$work"
trap 'rm -rf "$work"' EXIT

"$BIN" check "$SPEC"
"$BIN" check "$SPEC" --semantics=denotational
"$BIN" check "$SPEC" --json | grep -q '"ok":true'

run_case() {
    source=$1
    expected=$2
    printf '%s' "$source" > "$work/source.tz"
    actual=$("$BIN" run "$SPEC" --source-file "$work/source.tz")
    test "$actual" = "$expected" || {
        echo "expected $expected, got $actual for $source" >&2
        exit 1
    }
}

run_bytecode_case() {
    source=$1
    expected=$2
    printf '%s' "$source" > "$work/source.tz"
    "$BIN" compile "$SPEC" --source-file "$work/source.tz" > "$work/program.tbc"
    actual=$("$BIN" execute "$work/program.tbc")
    test "$actual" = "$expected" || {
        echo "bytecode expected $expected, got $actual for $source" >&2
        exit 1
    }
}

run_case "" "Unit"
run_case "let x = 2; x + 3;" "5"
run_case "let x = 1; .feature debug on; x; let y = 2; y + x;" "3"
run_case "var n = 0; while (n < 3) { n = n + 1; } n;" "3"
run_case "false && (1 / 0 == 0);" "false"
run_case "true || (1 / 0 == 0);" "true"
run_case "{ let x = 1; { let x = 2; x; } }" "Unit"
run_case "let x = 7; 8; if (true) { 9; } let y = 10;" "8"
run_case "-7 / 3; -7 % 3;" "-1"
printf '%s\n' '//' '/**/ 1 + 2 * 3; /* x */ 7 - 3 - 1;' > "$work/comments.tz"
test "$("$BIN" run "$SPEC" --source-file "$work/comments.tz")" = "3"

run_bytecode_case "let x = 2; x + 3;" "5"
run_bytecode_case "var n = 0; while (n < 3) { n = n + 1; } n;" "3"
run_bytecode_case "false && (1 / 0 == 0);" "false"
run_bytecode_case "let x = 7; 8; if (true) { 9; } let y = 10;" "8"

expect_error() {
    source=$1
    code=$2
    printf '%s' "$source" > "$work/source.tz"
    if "$BIN" run "$SPEC" --source-file "$work/source.tz" > "$work/out" 2> "$work/err"; then
        echo "expected $code for $source" >&2
        exit 1
    fi
    grep -q "$code" "$work/err" || {
        cat "$work/err" >&2
        exit 1
    }
}

expect_error "let x: bool = 1;" "E_TYPE"
expect_error "let x = 1; x = 2;" "E_IMMUTABLE"
expect_error "{ let x = 1; } x;" "E_UNBOUND"
expect_error "let x = 1; var x = 2;" "E_DUPLICATE"
expect_error "1 / 0;" "E_DIV_ZERO"
expect_error "/* open" "E_UNTERMINATED_COMMENT"

cat "$SPEC" > "$work/coverage.xns"
cat >> "$work/coverage.xns" <<'XNS'
coverage for TillyZ
{
    require Program
    require VariableDefinition
    require ExpressionStatement
}
XNS
"$BIN" check "$work/coverage.xns"
printf '%s' 'let x = 2; x + 3;' > "$work/source.tz"
test "$("$BIN" run "$work/coverage.xns" --source-file "$work/source.tz")" = "5"

"$BIN" build "$SPEC" --out "$work/bundle" > "$work/build.out"
crystal build --release "$work/bundle/tillyz.cr" -o "$work/tillyz"
printf '%s' 'let x = 2; x + 3;' > "$work/source.tz"
test "$("$work/tillyz" run "$work/source.tz")" = "5"
test "$("$work/tillyz" compile "$work/source.tz" | "$BIN" execute /dev/stdin)" = "5"

"$BIN" describe --json | grep -q '"coverage"'
echo "xenusynth checks passed"
