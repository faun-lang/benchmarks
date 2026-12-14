// Tree: build a complete binary tree, an allocation for each node, and sum it eight times.
// A C translation of Goose's bench/cpp/tree.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct Node {
    int32_t v;
    struct Node *l, *r;
} Node;

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static Node *build(int depth, uint64_t seed) {
    Node *n = malloc(sizeof *n);
    *n = (Node){.v = (int32_t)(seed % 1000)};
    if (depth) {
        n->l = build(depth - 1, xs_next(seed));
        n->r = build(depth - 1, xs_next(seed + 1));
    }
    return n;
}

static void destroy(Node *n) {
    if (!n) return;
    destroy(n->l);
    destroy(n->r);
    free(n);
}

// Every value in the tree, each mixed with the number of the pass, so that
// the eight passes are eight different sums.
static long long sum_tree(const Node *n, long long p) {
    long long s = n->v ^ p;
    if (n->l) s += sum_tree(n->l, p);
    if (n->r) s += sum_tree(n->r, p);
    return s;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: tree DEPTH\n");
        return 2;
    }
    int depth = strtoll(argv[1], NULL, 10);
    Node *root = build(depth, 12345);
    long long total = 0;
    for (long long p = 0; p < 8; p++) total += sum_tree(root, p);
    printf("%lld\n%lld\n", (1LL << (depth + 1)) - 1, total);
    destroy(root);
    return 0;
}
