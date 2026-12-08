// Graph: give each of V vertices a growing list of its edges, 8V in all,
// then search breadth first from four vertices and add up the distances.
// A C translation of Goose's bench/cpp/graph.cpp (Apache-2.0), its
// vector<vector> row, changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    int32_t *to;
    size_t count, room;
} Edges;

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: graph VERTICES\n");
        return 2;
    }
    uint64_t nv = strtoull(argv[1], NULL, 10), ne = nv * 8, r = 12345;
    Edges *adj = calloc(nv, sizeof *adj);
    for (uint64_t e = 0; e < ne; e++) {
        r = xs_next(r);
        Edges *edges = &adj[r % nv];
        if (edges->count == edges->room) {
            edges->room = edges->room ? edges->room * 2 : 1;
            edges->to = realloc(edges->to, edges->room * sizeof *edges->to);
        }
        edges->to[edges->count++] = (int32_t)((r >> 24) % nv);
    }

    int32_t *dist = malloc(nv * sizeof *dist), *queue = malloc(nv * sizeof *queue);
    long long total = 0;
    uint64_t seed = 999;
    for (int source = 0; source < 4; source++) {
        seed = xs_next(seed);
        int32_t start = (int32_t)(seed % nv);
        for (uint64_t v = 0; v < nv; v++) dist[v] = -1;
        size_t head = 0, tail = 0;
        dist[start] = 0;
        queue[tail++] = start;
        while (head < tail) {
            int32_t u = queue[head++], d = dist[u];
            const Edges *edges = &adj[u];
            total += d;
            for (size_t k = 0; k < edges->count; k++) {
                int32_t w = edges->to[k];
                if (dist[w] < 0) {
                    dist[w] = d + 1;
                    queue[tail++] = w;
                }
            }
        }
    }
    printf("%llu\n%lld\n", (unsigned long long)(nv + ne), total);
    for (uint64_t v = 0; v < nv; v++) free(adj[v].to);
    free(adj);
    free(dist);
    free(queue);
    return 0;
}
