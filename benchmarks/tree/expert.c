// Tree: build a complete binary tree in one array reserved for it, and sum it eight times.
// A C translation of Goose's bench/cpp/tree.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// A child is its index in the pool, and 0 is no child.
typedef struct {
    int32_t v;
    uint32_t l, r;
} Node;

static Node *pool;
static uint32_t pool_len;

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static uint32_t build(int depth, uint64_t seed) {
    uint32_t l = 0, r = 0;
    if (depth) {
        l = build(depth - 1, xs_next(seed));
        r = build(depth - 1, xs_next(seed + 1));
    }
    pool[pool_len] = (Node){(int32_t)(seed % 1000), l, r};
    return pool_len++;
}

// Every value in the tree, each mixed with the number of the pass, so that
// the eight passes are eight different sums.
static long long sum_tree(uint32_t n, long long p) {
    const Node *t = &pool[n];
    long long s = t->v ^ p;
    if (t->l) s += sum_tree(t->l, p);
    if (t->r) s += sum_tree(t->r, p);
    return s;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: tree DEPTH\n");
        return 2;
    }
    int depth = strtoll(argv[1], NULL, 10);
    // The number of nodes is known, so the pool never grows.
    pool = malloc(((size_t)1 << (depth + 1)) * sizeof *pool);
    pool[pool_len++] = (Node){0};
    uint32_t root = build(depth, 12345);
    long long total = 0;
    for (long long p = 0; p < 8; p++) total += sum_tree(root, p);
    printf("%lld\n%lld\n", (long long)pool_len - 1, total);
    free(pool);
    return 0;
}
