// Binary trees: build, count and free many trees, an allocation for each node.
// A C translation of Goose's bench/cpp/bintrees.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdio.h>
#include <stdlib.h>

#define MINDEPTH 4

typedef struct Node {
    struct Node *l, *r;
} Node;

static Node *make(int depth) {
    Node *n = malloc(sizeof *n);
    *n = (Node){0};
    if (depth) {
        n->l = make(depth - 1);
        n->r = make(depth - 1);
    }
    return n;
}

static long long check(const Node *n) {
    if (!n->l || !n->r) return 1;
    return 1 + check(n->l) + check(n->r);
}

static void destroy(Node *n) {
    if (!n) return;
    destroy(n->l);
    destroy(n->r);
    free(n);
}

// Build, count, free: a `free` for each node.
static long long tree_check(int depth) {
    Node *root = make(depth);
    long long c = check(root);
    destroy(root);
    return c;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: bintrees MAXDEPTH\n");
        return 2;
    }
    int maxdepth = strtoll(argv[1], NULL, 10);
    printf("%lld\n", tree_check(maxdepth + 1)); // The stretch tree.
    Node *lived = make(maxdepth);
    for (int d = MINDEPTH; d <= maxdepth; d += 2) {
        long long iters = 1LL << (maxdepth - d + MINDEPTH);
        long long sum = 0;
        for (long long i = 0; i < iters; i++) sum += tree_check(d);
        printf("%lld\n%d\n%lld\n", iters, d, sum);
    }
    printf("%lld\n", check(lived));
    destroy(lived);
    return 0;
}
