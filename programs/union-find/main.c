// Union-find: Kruskal's minimum spanning forest of a random graph, joined by union-find.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    uint64_t weight;
    uint32_t from, to;
} Edge;

static uint64_t state;

static uint64_t next_random(void) {
    state += 0x9e3779b97f4a7c15;
    uint64_t z = state;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

static int lighter(const void *a, const void *b) {
    uint64_t x = ((const Edge *)a)->weight, y = ((const Edge *)b)->weight;
    return (x > y) - (x < y);
}

static uint32_t *parent, *size;

// Path halving: each node passed points to its grandparent.
static uint32_t find(uint32_t x) {
    while (parent[x] != x) {
        parent[x] = parent[parent[x]];
        x = parent[x];
    }
    return x;
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    size_t m = 4 * n;
    Edge *edges = malloc(m * sizeof *edges);
    for (size_t i = 0; i < m; i++) {
        edges[i].from = next_random() % n;
        edges[i].to = next_random() % n;
        edges[i].weight = next_random() % 1000000;
    }
    qsort(edges, m, sizeof *edges, lighter);

    parent = malloc(n * sizeof *parent);
    size = malloc(n * sizeof *size);
    for (size_t v = 0; v < n; v++) {
        parent[v] = v;
        size[v] = 1;
    }
    uint64_t total = 0;
    size_t joined = 0;
    for (size_t i = 0; i < m; i++) {
        uint32_t a = find(edges[i].from), b = find(edges[i].to);
        if (a == b) continue;
        if (size[a] < size[b]) {
            uint32_t t = a;
            a = b;
            b = t;
        }
        parent[b] = a;
        size[a] += size[b];
        total += edges[i].weight;
        joined++;
    }
    printf("%llu %zu %zu\n", (unsigned long long)total, joined, n - joined);
    free(parent);
    free(size);
    free(edges);
}
