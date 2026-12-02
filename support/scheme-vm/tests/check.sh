#!/bin/sh
set -eu

tool=$1
work=$(mktemp -d "${TMPDIR:-${tool%/*}}/check.XXXXXX")
trap 'rm -rf "$work"' EXIT

emit_and_build() {
    "$tool" emit-c "$1" > "$work/program.c"
    # Allow CC to include an optional compiler launcher.
    ${CC:-cc} -std=c11 -pedantic -Wall -Wextra -Werror -I. \
        "$work/program.c" -o "$work/program"
}

check_result() {
    expected=$1
    source=$2
    printf '%s\n' "$expected" > "$work/expected"
    "$tool" run "$source" > "$work/vm"
    emit_and_build "$source"
    "$work/program" > "$work/native"
    diff -u "$work/expected" "$work/vm"
    diff -u "$work/expected" "$work/native"
}

check_runtime_error() {
    expected=$1
    cat > "$work/case.scm"
    printf 'runtime error: %s\n' "$expected" > "$work/expected"
    if "$tool" run "$work/case.scm" > "$work/stdout" 2> "$work/vm"; then
        echo 'expected the VM to fail' >&2
        exit 1
    fi
    test ! -s "$work/stdout"
    emit_and_build "$work/case.scm"
    if "$work/program" > "$work/stdout" 2> "$work/native"; then
        echo 'expected the generated program to fail' >&2
        exit 1
    fi
    test ! -s "$work/stdout"
    diff -u "$work/expected" "$work/vm"
    diff -u "$work/expected" "$work/native"
}

check_compile_error() {
    expected=$1
    cat > "$work/case.scm"
    printf 'compile error: %s\n' "$expected" > "$work/expected"
    if "$tool" emit-c "$work/case.scm" > "$work/c" 2> "$work/error"; then
        echo 'expected compilation to fail' >&2
        exit 1
    fi
    test ! -s "$work/c"
    diff -u "$work/expected" "$work/error"
}

check_result 42 examples/counter.scm
"$tool" dump examples/counter.scm > "$work/dump"
grep -q 'arity=1 captures=1' "$work/dump"
grep -q '(tail-call 3)' "$work/dump"

cat > "$work/case.scm" <<'EOF'
(define (even n) (if (= n 0) #t (odd (- n 1))))
(define (odd n) (if (= n 0) #f (even (- n 1))))
(even 100001)
EOF
check_result '#f' "$work/case.scm"

cat > "$work/case.scm" <<'EOF'
(define (factorial n) (if (= n 0) 1 (* n (factorial (- n 1)))))
(let ((x 10))
  (let ((x 99)
        (f (lambda (y) (lambda (z) (+ x (+ y z))))))
    (begin x
           (+ (factorial (if 0 4 0)) ((f 3) 5)))))
EOF
check_result 42 "$work/case.scm"

cat > "$work/case.scm" <<'EOF'
(define (make-sub left) (lambda (right) (- left right)))
(let ((a (make-sub 7)) (b (make-sub 50)))
  (a (b 40)))
EOF
check_result -3 "$work/case.scm"

cat > "$work/case.scm" <<'EOF'
((lambda (a b c d e f g h i j k l m n o p) (- p a))
 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16)
EOF
check_result 15 "$work/case.scm"

cat > "$work/case.scm" <<'EOF'
((if (= (+ 2147483647 1) -2147483648)
     (if (= (- -2147483648 1) 2147483647)
         (lambda () (< -2147483648 (* -2147483648 -2147483648)))
         #f)
     #f))
EOF
check_result '#t' "$work/case.scm"

printf '(lambda () 0)\n' > "$work/case.scm"
check_result '#<procedure>' "$work/case.scm"

check_runtime_error 'wrong number of arguments' <<'EOF'
((lambda (x) x))
EOF

check_runtime_error 'expected procedure' <<'EOF'
(1 2)
EOF

check_runtime_error 'expected integer operands' <<'EOF'
((lambda (x) x) (+ #t 1) (0))
EOF

check_runtime_error 'expected procedure' <<'EOF'
((0) (+ #t 1))
EOF

check_compile_error 'unbound identifier: missing' <<'EOF'
(if #t 1 missing)
EOF

check_compile_error 'invalid or duplicate parameter' <<'EOF'
((lambda (x x) x) 1 2)
EOF

check_compile_error 'expected a supported expression or signed 32-bit literal' <<'EOF'
2147483648
EOF

check_compile_error 'program must end with an expression' <<'EOF'
(define (f) 1)
EOF

printf 'Scheme VM and generated C agree with the expected results\n'
