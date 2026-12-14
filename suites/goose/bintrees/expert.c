// Binary trees: build, count and drop many trees in one array used again for each.
// A C translation of Goose's bench/cpp/bintrees.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define MINDEPTH 4

// A child is its index in the pool, and 0 is no child.
typedef struct {
    uint32_t l, r;
} Node;

typedef struct {
    Node *nodes;
    size_t len, room;
} Pool;

static uint32_t push(Pool *pool, Node node) {
    if (pool->len == pool->room) {
        pool->room = pool->room ? pool->room * 2 : 16;
        pool->nodes = realloc(pool->nodes, pool->room * sizeof *pool->nodes);
    }
    pool->nodes[pool->len] = node;
    return (uint32_t)pool->len++;
}

static uint32_t make(Pool *pool, int depth) {
    if (depth == 0) return push(pool, (Node){0, 0});
    uint32_t l = make(pool, depth - 1);
    uint32_t r = make(pool, depth - 1);
    return push(pool, (Node){l, r});
}

static long long check(const Pool *pool, uint32_t i) {
    uint32_t l = pool->nodes[i].l, r = pool->nodes[i].r;
    if (!l || !r) return 1;
    return 1 + check(pool, l) + check(pool, r);
}

// Every short-lived tree is built here, over the one before it.
static Pool scratch;

// Build, count, drop: the drop is setting one length.
static long long tree_check(int depth) {
    scratch.len = 0;
    push(&scratch, (Node){0, 0});
    uint32_t root = make(&scratch, depth);
    return check(&scratch, root);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: bintrees MAXDEPTH\n");
        return 2;
    }
    int maxdepth = strtoll(argv[1], NULL, 10);
    printf("%lld\n", tree_check(maxdepth + 1)); // The stretch tree.
    Pool lived = {0};
    push(&lived, (Node){0, 0});
    uint32_t lived_root = make(&lived, maxdepth);
    for (int d = MINDEPTH; d <= maxdepth; d += 2) {
        long long iters = 1LL << (maxdepth - d + MINDEPTH);
        long long sum = 0;
        for (long long i = 0; i < iters; i++) sum += tree_check(d);
        printf("%lld\n%d\n%lld\n", iters, d, sum);
    }
    printf("%lld\n", check(&lived, lived_root));
    free(lived.nodes);
    free(scratch.nodes);
    return 0;
}
