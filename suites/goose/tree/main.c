// Tree: build a complete binary tree, an allocation for each node, and sum it eight times.
// Goose's bench/cpp/tree.cpp, VARIANT 0, in C (Apache-2.0): see the suite's README for what differs.
// A pointer-linked binary tree: see bench/goose/tree.goose.
// The pass index is folded into every node's contribution so the eight passes
// are eight different computations; otherwise clang hoists the whole pure call
// out of the loop (see bench/notes.md).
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

typedef struct TNode {
    int32_t v;
    struct TNode *l, *r;
} TNode;

typedef TNode *Owned;
static Owned build(int depth, uint64_t seed) {
    TNode *n = calloc(1, sizeof *n);
    n->v = (int32_t)xs_mod(seed, 1000);
    if (depth) { n->l = build(depth - 1, xs_next(seed)); n->r = build(depth - 1, xs_next(seed + 1)); }
    return n;
}
// What unique_ptr's destructor does when the root goes out of scope.
static void destroy(TNode *n) { if (!n) return; destroy(n->l); destroy(n->r); free(n); }
static long long sum_tree(const TNode *n, long long p) {
    long long s = n->v ^ p;
    if (n->l) s += sum_tree(n->l, p);
    if (n->r) s += sum_tree(n->r, p);
    return s;
}
static long long node_count(int depth) { return (1LL << (depth + 1)) - 1; }

int main(int argc, char **argv) {
    char *end;
    long long depth = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || depth < 0) {
        fprintf(stderr, "usage: tree SIZE\n");
        return 2;
    }
    long long total = 0, count = 0;
    Owned root = build((int)depth, 12345);
    count = node_count((int)depth);
    for (long long p = 0; p < 8; p++) total += sum_tree(root, p);
    emit(count);
    emit(total);
    destroy(root);
    return 0;
}
