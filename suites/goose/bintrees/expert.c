// Binary trees: build, count and drop many trees in one array used again for each.
// Goose's bench/cpp/bintrees.cpp, VARIANT 1, in C (Apache-2.0): see the suite's README for what differs.
// The Benchmarks Game's binary-trees: see bench/goose/bintrees.goose. A great
// many short-lived complete binary trees are built, checked and thrown away,
// with one long-lived tree kept across the run. It is famously an allocator
// benchmark, which is exactly why it is here: the whole cost is allocation and
// teardown of 8-byte nodes.
// One vector arena per tree-building scope, cleared and reused between trees
// so its capacity is paid for once, with uint32 child indices and index 0 as
// the null sentinel.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// Matches goose's print(i64): decimal, one per line.
static inline void emit(long long v) { printf("%lld\n", v); }

static const int MINDEPTH = 4;

typedef struct { uint32_t l, r; } Node;     // 0 = null: index 0 is the sentinel slot.

typedef struct { Node *data; size_t size, cap; } NodeVec;

static void push_back(NodeVec *p, Node node) {
    if (p->size == p->cap) {
        p->cap = p->cap ? p->cap * 2 : 1;
        p->data = realloc(p->data, p->cap * sizeof *p->data);
    }
    p->data[p->size++] = node;
}

static NodeVec scratch;                     // Reused by every short-lived tree.

static uint32_t make(NodeVec *p, int depth) {
    if (depth == 0) { push_back(p, (Node){0, 0}); return (uint32_t)p->size - 1; }
    uint32_t l = make(p, depth - 1);
    uint32_t r = make(p, depth - 1);
    push_back(p, (Node){l, r});
    return (uint32_t)p->size - 1;
}

static long long check(const NodeVec *p, uint32_t i) {
    uint32_t l = p->data[i].l;
    if (!l) return 1;
    uint32_t r = p->data[i].r;
    if (!r) return 1;
    return 1 + check(p, l) + check(p, r);
}

// Build, check, discard: the discard is resetting one length.
static long long tree_check(int depth) {
    scratch.size = 0;
    push_back(&scratch, (Node){0, 0});
    uint32_t root = make(&scratch, depth);
    return check(&scratch, root);
}

int main(int argc, char **argv) {
    char *end;
    long long maxdepth = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || maxdepth < 0) {
        fprintf(stderr, "usage: bintrees SIZE\n");
        return 2;
    }
    emit(tree_check(maxdepth + 1));        // The stretch tree.
    NodeVec lived = {0};
    push_back(&lived, (Node){0, 0});
    uint32_t lroot = make(&lived, maxdepth);
    for (int d = MINDEPTH; d <= maxdepth; d += 2) {
        long long iters = 1LL << (maxdepth - d + MINDEPTH);
        long long sum = 0;
        for (long long i = 0; i < iters; i++) sum += tree_check(d);
        emit(iters);
        emit(d);
        emit(sum);
    }
    emit(check(&lived, lroot));
    free(lived.data);
    free(scratch.data);
    return 0;
}
