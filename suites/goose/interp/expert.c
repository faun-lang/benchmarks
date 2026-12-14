// Interpreter: build an expression tree in one array, and evaluate it eight times.
// Goose's bench/cpp/interp.cpp, VARIANT 2, in C (Apache-2.0): see the suite's README for what differs.
// Expression-tree evaluation: see bench/goose/interp.goose. The dispatch
// mechanism is the point. The pass index enters at the leaves so the eight
// evaluations differ; otherwise clang hoists the pure call out of the loop.
// A tagged union in an arena with a switch (the expert tier).
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static inline uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static inline uint64_t xs_mod(uint64_t x, uint64_t k) { return x % k; }

// Matches goose's print(i64): decimal, one per line.
static inline void emit(long long v) { printf("%lld\n", v); }

static const long long M = 1000003;

typedef struct { uint8_t tag; union { int32_t v; struct { uint32_t l, r; } b; uint32_t of; }; } Node;
static Node *pool;
static size_t pool_size, pool_cap;

static void pool_push(Node n) {
    if (pool_size == pool_cap) {
        pool_cap = pool_cap ? pool_cap * 2 : 1;
        pool = realloc(pool, pool_cap * sizeof *pool);
    }
    pool[pool_size++] = n;
}

static uint32_t build(int depth, uint64_t seed) {
    uint64_t s = xs_next(seed);
    if (depth == 0) {
        Node n; n.tag = 0; n.v = (int32_t)xs_mod(s, 1000); pool_push(n);
        return (uint32_t)pool_size - 1;
    }
    uint64_t k = xs_mod(s, 8);
    if (k < 1) {
        uint32_t a = build(depth - 1, s);
        Node n; n.tag = 3; n.of = a; pool_push(n);
        return (uint32_t)pool_size - 1;
    }
    uint32_t a = build(depth - 1, s);
    uint32_t b = build(depth - 1, xs_next(s));
    Node n; n.tag = (uint8_t)(k < 5 ? 1 : 2); n.b.l = a; n.b.r = b; pool_push(n);
    return (uint32_t)pool_size - 1;
}

static long long eval(uint32_t i, long long p) {
    const Node *n = &pool[i];
    switch (n->tag) {
        case 0: return (n->v + p) % M;
        case 1: return (eval(n->b.l, p) + eval(n->b.r, p)) % M;
        case 2: return (eval(n->b.l, p) * eval(n->b.r, p)) % M;
        default: return (M - eval(n->of, p)) % M;
    }
}

int main(int argc, char **argv) {
    char *end;
    long long depth = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || depth < 0) {
        fprintf(stderr, "usage: interp SIZE\n");
        return 2;
    }
    long long total = 0, count_out = 0;
    uint32_t root = build((int)depth, 12345);
    count_out = (long long)pool_size;
    for (long long p = 0; p < 8; p++) total = (total + eval(root, p)) % M;
    emit(count_out);
    emit(total);
    free(pool);
    return 0;
}
