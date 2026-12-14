// Graph: lay the 8V edges of V vertices out in one array, each vertex's
// together, by counting them and then filling them in. Then search breadth
// first from four vertices and add up the distances.
// Goose's bench/cpp/graph.cpp, VARIANT 1, in C (Apache-2.0): see the suite's README for what differs.
// Incremental adjacency build plus BFS: see bench/goose/graph.goose.
//   CSR, built with the two-pass count-then-fill: the fastest and most
//   compact thing a C++ programmer writes, and the most code.
//
// BFS distances are shortest paths, so the checksum does not depend on the
// order edges come out of the adjacency structure.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static inline uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static inline uint64_t xs_mod(uint64_t x, uint64_t k) { return x % k; }

static inline void emit(long long v) { printf("%lld\n", v); }

static const long long DEG = 8;
static const int SOURCES = 4;

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: graph SIZE\n");
        return 2;
    }
    const long long nv = n, ne = nv * DEG;
    uint64_t r = 12345;

    int32_t *esrc = calloc((size_t)ne, sizeof *esrc), *edst = calloc((size_t)ne, sizeof *edst);
    for (long long e = 0; e < ne; e++) {
        r = xs_next(r);
        esrc[(size_t)e] = (int32_t)xs_mod(r, (uint64_t)nv);
        edst[(size_t)e] = (int32_t)xs_mod(r >> 24, (uint64_t)nv);
    }
    int32_t *start = calloc((size_t)nv + 1, sizeof *start);
    for (long long e = 0; e < ne; e++) start[(size_t)esrc[(size_t)e] + 1]++;
    for (long long v = 0; v < nv; v++) start[(size_t)v + 1] += start[(size_t)v];
    int32_t *fill = malloc(((size_t)nv + 1) * sizeof *fill), *out = calloc((size_t)ne, sizeof *out);
    memcpy(fill, start, ((size_t)nv + 1) * sizeof *fill);
    for (long long e = 0; e < ne; e++) out[(size_t)fill[(size_t)esrc[(size_t)e]]++] = edst[(size_t)e];

    int32_t *dist = calloc((size_t)nv, sizeof *dist);
    int32_t *q = malloc((size_t)nv * sizeof *q);
    size_t q_size = 0;
    long long total = 0;
    uint64_t seed = 999;
    for (int s = 0; s < SOURCES; s++) {
        seed = xs_next(seed);
        long long srcv = (long long)xs_mod(seed, (uint64_t)nv);
        for (long long v = 0; v < nv; v++) dist[(size_t)v] = -1;
        q_size = 0;
        dist[(size_t)srcv] = 0;
        q[q_size++] = (int32_t)srcv;
        for (size_t qh = 0; qh < q_size; qh++) {
            long long u = q[qh];
            long long d = dist[(size_t)u];
            total += d;
            for (int32_t k = start[(size_t)u]; k < start[(size_t)u + 1]; k++) {
                int32_t w = out[(size_t)k];
                if (dist[(size_t)w] < 0) { dist[(size_t)w] = (int32_t)(d + 1); q[q_size++] = w; }
            }
        }
    }
    emit(nv + ne);
    emit(total);
    free(esrc);
    free(edst);
    free(start);
    free(fill);
    free(out);
    free(dist);
    free(q);
    return 0;
}
