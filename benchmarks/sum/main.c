// Sum: build a flat array of numbers, and scan it eight times.
// A C translation of Goose's bench/cpp/sum.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: sum SIZE\n");
        return 2;
    }
    long long n = strtoll(argv[1], NULL, 10);
    int32_t *data = NULL;
    size_t len = 0, room = 0;
    uint64_t r = 12345;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        if (len == room) {
            room = room ? room * 2 : 16;
            data = realloc(data, room * sizeof *data);
        }
        data[len++] = (int32_t)(r % 1000);
    }
    long long total = 0;
    // The `^ p` keeps the passes from collapsing into one multiply.
    for (long long p = 0; p < 8; p++)
        for (size_t i = 0; i < len; i++) total += data[i] ^ p;
    printf("%zu\n%lld\n", len, total);
    free(data);
    return 0;
}
