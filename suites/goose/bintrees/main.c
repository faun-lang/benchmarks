// Binary trees: build, count and free many trees, an allocation for each node.
// Goose's bench/cpp/bintrees.cpp, VARIANT 0, in C (Apache-2.0): see the suite's README for what differs.
// The Benchmarks Game's binary-trees: see bench/goose/bintrees.goose. A great
// many short-lived complete binary trees are built, checked and thrown away,
// with one long-lived tree kept across the run. It is famously an allocator
// benchmark, which is exactly why it is here: the whole cost is allocation and
// teardown of 8-byte nodes.
#include <stdio.h>
#include <stdlib.h>

// Matches goose's print(i64): decimal, one per line.
static inline void emit(long long v) { printf("%lld\n", v); }

static const int MINDEPTH = 4;

typedef struct Node { struct Node *l, *r; } Node;

static Node *make(int depth) {
    if (depth == 0) return calloc(1, sizeof(Node));
    Node *l = make(depth - 1);
    Node *r = make(depth - 1);
    Node *n = calloc(1, sizeof(Node));
    n->l = l;
    n->r = r;
    return n;
}

static long long check(const Node *n) {
    if (!n->l) return 1;
    if (!n->r) return 1;
    return 1 + check(n->l) + check(n->r);
}

static void destroy(Node *n) {
    if (!n) return;
    destroy(n->l);
    destroy(n->r);
    free(n);
}

// Build, check, discard: the discard is a free per node.
static long long tree_check(int depth) {
    Node *root = make(depth);
    long long c = check(root);
    destroy(root);
    return c;
}

int main(int argc, char **argv) {
    char *end;
    long long maxdepth = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || maxdepth < 0) {
        fprintf(stderr, "usage: bintrees SIZE\n");
        return 2;
    }
    emit(tree_check(maxdepth + 1));        // The stretch tree.
    Node *lroot = make(maxdepth);
    for (int d = MINDEPTH; d <= maxdepth; d += 2) {
        long long iters = 1LL << (maxdepth - d + MINDEPTH);
        long long sum = 0;
        for (long long i = 0; i < iters; i++) sum += tree_check(d);
        emit(iters);
        emit(d);
        emit(sum);
    }
    emit(check(lroot));
    destroy(lroot);
    return 0;
}
