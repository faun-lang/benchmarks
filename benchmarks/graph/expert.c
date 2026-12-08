// Graph: lay the 8V edges of V vertices out in one array, each vertex's
// together, by counting them and then filling them in. Then search breadth
// first from four vertices and add up the distances.
// A C translation of Goose's bench/cpp/graph.cpp (Apache-2.0), its CSR row,
// changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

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
    int32_t *from = malloc(ne * sizeof *from), *to = malloc(ne * sizeof *to);
    for (uint64_t e = 0; e < ne; e++) {
        r = xs_next(r);
        from[e] = (int32_t)(r % nv);
        to[e] = (int32_t)((r >> 24) % nv);
    }
    int32_t *start = calloc(nv + 1, sizeof *start);
    for (uint64_t e = 0; e < ne; e++) start[from[e] + 1]++;
    for (uint64_t v = 0; v < nv; v++) start[v + 1] += start[v];
    int32_t *fill = malloc((nv + 1) * sizeof *fill), *out = malloc(ne * sizeof *out);
    memcpy(fill, start, (nv + 1) * sizeof *fill);
    for (uint64_t e = 0; e < ne; e++) out[fill[from[e]]++] = to[e];

    int32_t *dist = malloc(nv * sizeof *dist), *queue = malloc(nv * sizeof *queue);
    long long total = 0;
    uint64_t seed = 999;
    for (int source = 0; source < 4; source++) {
        seed = xs_next(seed);
        int32_t first = (int32_t)(seed % nv);
        for (uint64_t v = 0; v < nv; v++) dist[v] = -1;
        size_t head = 0, tail = 0;
        dist[first] = 0;
        queue[tail++] = first;
        while (head < tail) {
            int32_t u = queue[head++], d = dist[u];
            total += d;
            for (int32_t k = start[u]; k < start[u + 1]; k++) {
                int32_t w = out[k];
                if (dist[w] < 0) {
                    dist[w] = d + 1;
                    queue[tail++] = w;
                }
            }
        }
    }
    printf("%llu\n%lld\n", (unsigned long long)(nv + ne), total);
    free(from);
    free(to);
    free(start);
    free(fill);
    free(out);
    free(dist);
    free(queue);
    return 0;
}
