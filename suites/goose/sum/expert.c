// Sum: build a flat array of numbers, its room asked for at once, and scan it eight times.
// Goose's bench/cpp/sum.cpp, VARIANT 1, in C (Apache-2.0): see the suite's README for what differs.
// Control: see bench/goose/sum.goose.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static inline uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static inline uint64_t xs_mod(uint64_t x, uint64_t k) { return x % k; }

// Matches goose's print(i64): decimal, one per line.
static inline void emit(long long v) { printf("%lld\n", v); }

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: sum SIZE\n");
        return 2;
    }
    int32_t *data = NULL;
    size_t data_size = 0, data_cap = 0;
    data_cap = (size_t)n;
    data = malloc(data_cap * sizeof *data);
    uint64_t r = 12345;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        if (data_size == data_cap) {
            data_cap = data_cap ? data_cap * 2 : 1;
            data = realloc(data, data_cap * sizeof *data);
        }
        data[data_size++] = (int32_t)xs_mod(r, 1000);
    }
    long long total = 0;
    for (long long p = 0; p < 8; p++)
        for (size_t i = 0; i < data_size; i++) total += data[i] ^ p;
    emit((long long)data_size);
    emit(total);
    free(data);
    return 0;
}
