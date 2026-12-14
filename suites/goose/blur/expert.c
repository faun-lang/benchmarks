// Blur: 16 passes of a 3x3 blur over a square image of bytes, a row at a
// time through pointers the compiler is told do not overlap.
// A C translation of Goose's bench/cpp/blur.cpp (Apache-2.0), its row
// pointers row, changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static void blur(const uint8_t *restrict src, uint8_t *restrict dst, size_t w) {
    for (size_t y = 1; y + 1 < w; y++) {
        const uint8_t *restrict above = src + (y - 1) * w;
        const uint8_t *restrict here = above + w;
        const uint8_t *restrict below = here + w;
        uint8_t *restrict out = dst + y * w;
        for (size_t x = 1; x + 1 < w; x++) {
            int sum = above[x - 1] + above[x] * 2 + above[x + 1]
                    + here[x - 1] * 2 + here[x] * 4 + here[x + 1] * 2
                    + below[x - 1] + below[x] * 2 + below[x + 1];
            out[x] = (uint8_t)(sum >> 4);
        }
    }
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: blur WIDTH\n");
        return 2;
    }
    size_t w = strtoull(argv[1], NULL, 10);
    // The edges are never written, so the second image's stay zero.
    uint8_t *a = malloc(w * w), *b = calloc(w * w, 1);
    uint64_t r = 12345;
    for (size_t i = 0; i < w * w; i++) {
        r = xs_next(r);
        a[i] = (uint8_t)(r % 256);
    }
    for (int pass = 0; pass < 16 / 2; pass++) {
        blur(a, b, w);
        blur(b, a, w);
    }
    long long total = 0;
    for (size_t i = 0; i < w * w; i++) total += a[i];
    printf("%zu\n%lld\n", w, total);
    free(a);
    free(b);
    return 0;
}
