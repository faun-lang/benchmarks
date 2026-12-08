// Blur: 16 passes of a 3x3 blur over a square image of bytes, each pixel
// found by its index in one flat array.
// A C translation of Goose's bench/cpp/blur.cpp (Apache-2.0), its flat
// indexing row, changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static void blur(const uint8_t *src, uint8_t *dst, size_t w) {
    for (size_t y = 1; y + 1 < w; y++) {
        for (size_t x = 1; x + 1 < w; x++) {
            size_t i = y * w + x;
            int sum = src[i - w - 1] + src[i - w] * 2 + src[i - w + 1]
                    + src[i - 1] * 2 + src[i] * 4 + src[i + 1] * 2
                    + src[i + w - 1] + src[i + w] * 2 + src[i + w + 1];
            dst[i] = (uint8_t)(sum >> 4);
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
