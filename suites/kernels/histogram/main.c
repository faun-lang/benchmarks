// Histogram: equalize the brightness of a colour image of bytes by its
// histogram, keeping its colour, after Halide's apps/hist (MIT), over a
// window of a taller image that moves down a row each round.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define ROUNDS 12

static uint64_t next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static float clamp(float v, float lo, float hi) { return v < lo ? lo : v > hi ? hi : v; }

// The colour planes `in`, each `w` by `h` and `stride` apart, equalized
// into `out`, using `luma` for scratch.
static void equalize(const uint8_t *in, size_t stride, int w, int h, float *luma, uint8_t *out) {
    size_t n = (size_t)w * h;
    const uint8_t *red = in, *green = in + stride, *blue = in + 2 * stride;
    int hist[256] = {0};
    for (size_t i = 0; i < n; i++) {
        luma[i] = 0.299f * red[i] + 0.587f * green[i] + 0.114f * blue[i];
        hist[(int)clamp(luma[i], 0, 255)]++;
    }
    int cdf[256];
    cdf[0] = hist[0];
    for (int b = 1; b < 256; b++) cdf[b] = cdf[b - 1] + hist[b];
    float scale = 255.0f / (h * w);
    for (size_t i = 0; i < n; i++) {
        float y = luma[i];
        float cr = (red[i] - y) * 0.713f + 128;
        float cb = (blue[i] - y) * 0.564f + 128;
        float eq = clamp(cdf[(uint8_t)clamp(y, 0, 255)] * scale, 0, 255);
        out[i] = (uint8_t)clamp(eq + (cr - 128) * 1.4f, 0, 255);
        out[n + i] = (uint8_t)clamp(eq - 0.343f * (cb - 128) - 0.711f * (cr - 128), 0, 255);
        out[2 * n + i] = (uint8_t)clamp(eq + 1.765f * (cb - 128), 0, 255);
    }
}

int main(int argc, char **argv) {
    int w = atoi(argv[1]), h = w;
    // Each colour plane is ROUNDS rows taller than a round's window.
    size_t stride = (size_t)w * (h + ROUNDS), n = (size_t)w * h;
    uint8_t *input = malloc(3 * stride);
    uint64_t r = 12345;
    for (size_t i = 0; i < 3 * stride; i++) {
        r = next(r);
        input[i] = (uint8_t)(r % 256);
    }
    float *luma = malloc(n * sizeof(float));
    uint8_t *output = malloc(3 * n);
    // The sum of every byte of every round's output.
    long long checksum = 0;
    for (int round = 0; round < ROUNDS; round++) {
        equalize(input + (size_t)round * w, stride, w, h, luma, output);
        for (size_t i = 0; i < 3 * n; i++) checksum += output[i];
    }
    printf("%d\n%lld\n", w, checksum);
    free(input), free(luma), free(output);
    return 0;
}
