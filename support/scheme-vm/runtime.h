#ifndef SCHEME_VM_RUNTIME_H
#define SCHEME_VM_RUNTIME_H

#include <inttypes.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>

enum { MAX_ARITY = 16 };

typedef struct Closure Closure;

typedef struct {
    enum { INTEGER, BOOLEAN, PROCEDURE } tag;
    union {
        uint32_t word;
        bool truth;
        const Closure *closure;
    } as;
} Value;

struct Closure {
    size_t function;
    size_t arity;
    size_t capture_count;
    const Value *captures;
};

typedef struct {
    const Closure *next;
    Value arguments[MAX_ARITY];
} Invocation;

typedef Value (*Body)(Invocation *, const Closure *);
static Body body_for(size_t id);

struct Allocation {
    struct Allocation *next;
    Closure closure;
    Value captures[];
};

static struct Allocation *allocations;

static inline void release_closures(void)
{
    while (allocations != NULL) {
        struct Allocation *old = allocations;
        allocations = old->next;
        free(old);
    }
}

static inline _Noreturn void fail(const char *message)
{
    fprintf(stderr, "runtime error: %s\n", message);
    release_closures();
    exit(EXIT_FAILURE);
}

static inline Value integer(uint32_t word)
{
    return (Value){ .tag = INTEGER, .as.word = word };
}

static inline Value boolean(bool truth)
{
    return (Value){ .tag = BOOLEAN, .as.truth = truth };
}

static inline Value procedure(const Closure *closure)
{
    return (Value){ .tag = PROCEDURE, .as.closure = closure };
}

static inline bool is_false(Value value)
{
    return value.tag == BOOLEAN && !value.as.truth;
}

static inline int64_t signed_word(uint32_t word)
{
    if (word < UINT32_C(2147483648))
        return (int64_t)word;
    return (int64_t)word - INT64_C(4294967296);
}

enum Operation { OP_add, OP_sub, OP_mul, OP_equal, OP_less };

static inline Value binary(enum Operation operation, Value left, Value right)
{
    if (left.tag != INTEGER || right.tag != INTEGER)
        fail("expected integer operands");

    uint64_t a = left.as.word;
    uint64_t b = right.as.word;
    switch (operation) {
    case OP_add: return integer((uint32_t)(a + b));
    case OP_sub: return integer((uint32_t)(a - b));
    case OP_mul: return integer((uint32_t)(a * b));
    case OP_equal: return boolean(a == b);
    case OP_less: return boolean(signed_word(left.as.word) < signed_word(right.as.word));
    }
    abort();
}

static inline Value close_over(size_t id, size_t arity,
                               const Invocation *frame, const Closure *self)
{
    size_t count = self->arity + self->capture_count;
    if (count > (SIZE_MAX - sizeof(struct Allocation)) / sizeof(Value))
        fail("closure too large");

    struct Allocation *allocation = malloc(sizeof(*allocation) + count * sizeof(Value));
    if (allocation == NULL)
        fail("out of memory");

    allocation->next = allocations;
    allocations = allocation;
    for (size_t i = 0; i < self->arity; ++i)
        allocation->captures[i] = frame->arguments[i];
    for (size_t i = 0; i < self->capture_count; ++i)
        allocation->captures[self->arity + i] = self->captures[i];

    allocation->closure = (Closure){ id, arity, count, allocation->captures };
    return procedure(&allocation->closure);
}

static inline void schedule(Invocation *frame, Value callee, size_t argc,
                            const Value arguments[])
{
    if (callee.tag != PROCEDURE)
        fail("expected procedure");
    if (callee.as.closure->arity != argc)
        fail("wrong number of arguments");

    for (size_t i = 0; i < argc; ++i)
        frame->arguments[i] = arguments[i];
    frame->next = callee.as.closure;
}

static inline Value invoke(Value callee, size_t argc, const Value arguments[])
{
    Invocation frame;
    schedule(&frame, callee, argc, arguments);
    for (;;) {
        const Closure *self = frame.next;
        frame.next = NULL;
        Value result = body_for(self->function)(&frame, self);
        if (frame.next == NULL)
            return result;
    }
}

static inline void print_value(Value value)
{
    switch (value.tag) {
    case INTEGER: printf("%" PRId64 "\n", signed_word(value.as.word)); break;
    case BOOLEAN: puts(value.as.truth ? "#t" : "#f"); break;
    case PROCEDURE: puts("#<procedure>"); break;
    }
}

#endif
