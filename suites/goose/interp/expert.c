// Interpreter: build an expression tree in one array, and evaluate it eight times.
// A C translation of Goose's bench/cpp/interp.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define M 1000003LL

enum { NUM, ADD, MUL, NEG };

// A child is its index in the pool.
typedef struct {
    uint8_t kind;
    union {
        int32_t v;
        struct { uint32_t l, r; };
        uint32_t of;
    };
} Node;

static Node *pool;
static size_t pool_len, pool_room;

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static uint32_t push(Node node) {
    if (pool_len == pool_room) {
        pool_room = pool_room ? pool_room * 2 : 16;
        pool = realloc(pool, pool_room * sizeof *pool);
    }
    pool[pool_len] = node;
    return (uint32_t)pool_len++;
}

static uint32_t build(int depth, uint64_t seed) {
    uint64_t s = xs_next(seed);
    if (depth == 0) return push((Node){.kind = NUM, .v = (int32_t)(s % 1000)});
    uint64_t k = s % 8;
    if (k < 1) {
        uint32_t a = build(depth - 1, s);
        return push((Node){.kind = NEG, .of = a});
    }
    uint32_t a = build(depth - 1, s);
    uint32_t b = build(depth - 1, xs_next(s));
    return push((Node){.kind = k < 5 ? ADD : MUL, .l = a, .r = b});
}

// The pass is added at the leaves, so that the eight evaluations differ.
static long long eval(uint32_t i, long long p) {
    const Node *n = &pool[i];
    switch (n->kind) {
    case NUM: return (n->v + p) % M;
    case ADD: return (eval(n->l, p) + eval(n->r, p)) % M;
    case MUL: return (eval(n->l, p) * eval(n->r, p)) % M;
    default: return (M - eval(n->of, p)) % M;
    }
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: interp DEPTH\n");
        return 2;
    }
    int depth = strtoll(argv[1], NULL, 10);
    uint32_t root = build(depth, 12345);
    long long total = 0;
    for (long long p = 0; p < 8; p++) total = (total + eval(root, p)) % M;
    printf("%zu\n%lld\n", pool_len, total);
    free(pool);
    return 0;
}
