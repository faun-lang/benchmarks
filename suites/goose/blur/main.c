// Blur: 16 passes of a 3x3 blur over a square image of bytes, each pixel
// found by its index in one flat array.
// Goose's bench/cpp/blur.cpp, VARIANT 0, in C (Apache-2.0): see the suite's README for what differs.
// A 3x3 Gaussian blur over a WxW 8-bit image, ping-ponged between two
// buffers for 16 passes: see bench/goose/blur.goose (and blur_rows.goose for
// the row-sliced form). Flat scalar data and nine loads per pixel, so there is
// nothing here for a memory model to win -- this row exists to measure what a
// checked language gives up on a stencil kernel.
// The border pixels are never written, so they keep the values they were
// initialised with, in both buffers.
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

static const int PASSES = 16;

static void blur(const uint8_t *src, uint8_t *dst, long long W) {
    for (long long y = 1; y < W - 1; y++) {
        for (long long x = 1; x < W - 1; x++) {
            long long i = y * W + x;
            int s = src[(size_t)(i - W - 1)]     + src[(size_t)(i - W)] * 2 + src[(size_t)(i - W + 1)]
                  + src[(size_t)(i - 1)] * 2     + src[(size_t)i] * 4       + src[(size_t)(i + 1)] * 2
                  + src[(size_t)(i + W - 1)]     + src[(size_t)(i + W)] * 2 + src[(size_t)(i + W + 1)];
            dst[(size_t)i] = (uint8_t)(s >> 4);
        }
    }
}

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: blur SIZE\n");
        return 2;
    }
    long long W = n;
    uint8_t *a = NULL, *b = NULL;
    size_t a_size = 0, a_cap = 0, b_size = 0, b_cap = 0;
    uint64_t r = 12345;
    for (long long i = 0; i < W * W; i++) {
        r = xs_next(r);
        if (a_size == a_cap) {
            a_cap = a_cap ? a_cap * 2 : 1;
            a = realloc(a, a_cap);
        }
        a[a_size++] = (uint8_t)xs_mod(r, 256);
        if (b_size == b_cap) {
            b_cap = b_cap ? b_cap * 2 : 1;
            b = realloc(b, b_cap);
        }
        b[b_size++] = 0;
    }
    for (int p = 0; p < PASSES / 2; p++) { blur(a, b, W); blur(b, a, W); }
    long long total = 0;
    for (size_t i = 0; i < a_size; i++) total += a[i];
    emit(W);
    emit(total);
    free(a);
    free(b);
    return 0;
}
