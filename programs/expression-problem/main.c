// The expression problem: three kinds of expression, three operations on them.
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct Expr {
    enum { NUMBER, ADD, MULTIPLY } kind;
    union {
        uint64_t number;
        struct {
            struct Expr *a, *b;
        };
    };
} Expr;

static Expr *number(uint64_t number) {
    Expr *expr = malloc(sizeof *expr);
    *expr = (Expr){.kind = NUMBER, .number = number};
    return expr;
}

static Expr *operation(int kind, Expr *a, Expr *b) {
    Expr *expr = malloc(sizeof *expr);
    *expr = (Expr){.kind = kind, .a = a, .b = b};
    return expr;
}

static void free_expr(Expr *expr) {
    if (expr->kind != NUMBER) {
        free_expr(expr->a);
        free_expr(expr->b);
    }
    free(expr);
}

static size_t count(const Expr *expr) {
    if (expr->kind == NUMBER) return 1;
    return 1 + count(expr->a) + count(expr->b);
}

static uint64_t evaluate(const Expr *expr) {
    switch (expr->kind) {
    case NUMBER: return expr->number;
    case ADD: return evaluate(expr->a) + evaluate(expr->b);
    case MULTIPLY: return evaluate(expr->a) * evaluate(expr->b);
    }
    return 0;
}

static bool is(const Expr *expr, uint64_t n) {
    return expr->kind == NUMBER && expr->number == n;
}

static Expr *keep(Expr *kept, Expr *dropped) {
    free_expr(dropped);
    return kept;
}

static Expr *simplify(const Expr *expr) {
    if (expr->kind == NUMBER) return number(expr->number);
    Expr *a = simplify(expr->a), *b = simplify(expr->b);
    if (expr->kind == ADD) {
        if (is(a, 0)) return keep(b, a);
        if (is(b, 0)) return keep(a, b);
    } else {
        if (is(a, 0) || is(b, 1)) return keep(a, b);
        if (is(b, 0) || is(a, 1)) return keep(b, a);
    }
    return operation(expr->kind, a, b);
}

static uint64_t next(uint64_t seed) {
    return seed * 6364136223846793005u + 1442695040888963407u;
}

static Expr *build(int depth, uint64_t seed) {
    if (depth == 0) return number((seed >> 33) % 4);
    Expr *a = build(depth - 1, next(seed)), *b = build(depth - 1, next(seed + 1));
    return operation((seed >> 40) % 2 == 0 ? ADD : MULTIPLY, a, b);
}

int main(int argc, char **argv) {
    int depth = argc > 1 ? atoi(argv[1]) : 1;
    Expr *expr = build(depth, 1), *simple = simplify(expr);
    printf("%zu parts make %" PRIu64 "\n", count(expr), evaluate(expr));
    printf("%zu parts make %" PRIu64 "\n", count(simple), evaluate(simple));
    free_expr(expr);
    free_expr(simple);
}
