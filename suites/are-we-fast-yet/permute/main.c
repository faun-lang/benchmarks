// Permute: walk every permutation of seven numbers by swapping in place, as many times as asked.
// A C translation of Are We Fast Yet's benchmarks/C++/src/permute.h (MIT), changed to take its number of iterations as an argument.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    int32_t count;
    int32_t checksum;
    int32_t *v;
} Permute;

static void swap(Permute *p, int32_t i, int32_t j) {
    int32_t tmp = p->v[i];
    p->v[i] = p->v[j];
    p->v[j] = tmp;
}

static void permute(Permute *p, int32_t n) {
    p->count += 1;
    if (n != 1) {
        permute(p, n - 1);
        for (int32_t i = n - 2; i >= 0; i -= 1) {
            swap(p, n - 1, i);
            permute(p, n - 1);
            swap(p, n - 1, i);
        }
    } else {
        p->checksum = ((p->checksum * 31) + p->v[0]) & 65535;
    }
}

static int32_t benchmark(Permute *p) {
    p->count = 0;
    p->checksum = 0;
    p->v = malloc(7 * sizeof *p->v);
    for (int32_t i = 0; i < 7; i += 1) p->v[i] = i;
    permute(p, 7);
    free(p->v);
    return p->checksum;
}

static bool verify_result(const Permute *p, int32_t result) {
    return result == 720 && p->count == 8660;
}

int main(int argc, char **argv) {
    char *end;
    int64_t iterations = argc > 1 ? strtoll(argv[1], &end, 10) : 0;
    if (iterations <= 0 || *end != '\0') {
        fprintf(stderr, "usage: permute ITERATIONS\n");
        return 2;
    }
    Permute p;
    int64_t total = 0;
    for (int64_t i = 0; i < iterations; i += 1) {
        int32_t result = benchmark(&p);
        if (!verify_result(&p, result)) {
            printf("Benchmark failed with incorrect result\n");
            return 1;
        }
        total += result;
    }
    printf("ok\n%lld\n", (long long)total);
    return 0;
}
