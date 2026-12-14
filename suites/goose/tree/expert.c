// Tree: build a complete binary tree in one array reserved for it, and sum it eight times.
// Goose's bench/cpp/tree.cpp, VARIANT 2, in C (Apache-2.0): see the suite's README for what differs.
// A pointer-linked binary tree: see bench/goose/tree.goose.
// The pass index is folded into every node's contribution so the eight passes
// are eight different computations; otherwise clang hoists the whole pure call
// out of the loop (see bench/notes.md).
// One arena vector with uint32 child indices, exactly reserved: no per-node
// allocation and no teardown, which is what the Goose version gets for free.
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

typedef struct { int32_t v; uint32_t l, r; } TNode;   // 0 = null: node 0 is a leaf sentinel slot
static TNode *pool;
static size_t pool_size, pool_cap;

static void pool_push(TNode t) {
    if (pool_size == pool_cap) {
        pool_cap = pool_cap ? pool_cap * 2 : 1;
        pool = realloc(pool, pool_cap * sizeof *pool);
    }
    pool[pool_size++] = t;
}

static uint32_t build(int depth, uint64_t seed) {
    if (depth == 0) { pool_push((TNode){(int32_t)xs_mod(seed, 1000), 0, 0}); return (uint32_t)pool_size - 1; }
    uint32_t l = build(depth - 1, xs_next(seed));
    uint32_t r = build(depth - 1, xs_next(seed + 1));
    pool_push((TNode){(int32_t)xs_mod(seed, 1000), l, r});
    return (uint32_t)pool_size - 1;
}
static long long sum_tree(uint32_t n, long long p) {
    const TNode *t = &pool[n];
    long long s = t->v ^ p;
    if (t->l) s += sum_tree(t->l, p);
    if (t->r) s += sum_tree(t->r, p);
    return s;
}

int main(int argc, char **argv) {
    char *end;
    long long depth = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || depth < 0) {
        fprintf(stderr, "usage: tree SIZE\n");
        return 2;
    }
    long long total = 0, count = 0;
    pool_cap = (size_t)((1LL << (depth + 1)));   // The node count is known here.
    pool = malloc(pool_cap * sizeof *pool);
    pool_push((TNode){0, 0, 0});              // Index 0 is the null sentinel.
    uint32_t root = build((int)depth, 12345);
    count = (long long)pool_size - 1;
    for (long long p = 0; p < 8; p++) total += sum_tree(root, p);
    emit(count);
    emit(total);
    free(pool);
    return 0;
}
