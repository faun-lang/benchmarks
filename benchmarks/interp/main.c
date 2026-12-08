// Interpreter: build an expression tree, an allocation for each node, and evaluate it eight times.
// A C translation of Goose's bench/cpp/interp.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define M 1000003LL

typedef struct Expr {
    enum { NUM, ADD, MUL, NEG } kind;
    union {
        int32_t v;
        struct { struct Expr *l, *r; };
        struct Expr *of;
    };
} Expr;

static long long count;

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static Expr *node(int kind) {
    Expr *e = malloc(sizeof *e);
    e->kind = kind;
    count++;
    return e;
}

static Expr *build(int depth, uint64_t seed) {
    uint64_t s = xs_next(seed);
    if (depth == 0) {
        Expr *e = node(NUM);
        e->v = (int32_t)(s % 1000);
        return e;
    }
    uint64_t k = s % 8;
    if (k < 1) {
        Expr *e = node(NEG);
        e->of = build(depth - 1, s);
        return e;
    }
    Expr *e = node(k < 5 ? ADD : MUL);
    e->l = build(depth - 1, s);
    e->r = build(depth - 1, xs_next(s));
    return e;
}

// The pass is added at the leaves, so that the eight evaluations differ.
static long long eval(const Expr *e, long long p) {
    switch (e->kind) {
    case NUM: return (e->v + p) % M;
    case ADD: return (eval(e->l, p) + eval(e->r, p)) % M;
    case MUL: return (eval(e->l, p) * eval(e->r, p)) % M;
    default: return (M - eval(e->of, p)) % M;
    }
}

static void destroy(Expr *e) {
    if (e->kind == NEG) {
        destroy(e->of);
    } else if (e->kind != NUM) {
        destroy(e->l);
        destroy(e->r);
    }
    free(e);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: interp DEPTH\n");
        return 2;
    }
    int depth = strtoll(argv[1], NULL, 10);
    Expr *root = build(depth, 12345);
    long long total = 0;
    for (long long p = 0; p < 8; p++) total = (total + eval(root, p)) % M;
    printf("%lld\n%lld\n", count, total);
    destroy(root);
    return 0;
}
