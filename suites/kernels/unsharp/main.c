// Unsharp: sharpen a colour image by its difference from a Gaussian blur of
// its gray, after Halide's apps/unsharp (MIT), over a window of a taller
// image that moves down a row each round.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define ROUNDS 16

static uint64_t next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

// Halide's kernel for a sigma of 1.5, exp(-x^2 / (2 sigma^2)) / (sqrt(2 pi) sigma)
// for x from 0 to 3, worked out in floats.
static const float kernel[4] = {0.265961498f, 0.212965325f, 0.109340042f, 0.0359939747f};

static int clamp(int v, int lo, int hi) { return v < lo ? lo : v > hi ? hi : v; }

// The sharpened image of the colour planes `in`, each `w` by `h` and
// `stride` apart, into `out`, using `gray` and `blur` for scratch.
static void unsharp(const float *in, size_t stride, int w, int h, float *gray, float *blur_y,
                    float *out) {
    size_t n = (size_t)w * h;
    for (size_t i = 0; i < n; i++)
        gray[i] = 0.299f * in[i] + 0.587f * in[stride + i] + 0.114f * in[2 * stride + i];
    for (int y = 0; y < h; y++) {
        const float *rows[7];
        for (int d = -3; d <= 3; d++) rows[d + 3] = gray + (size_t)clamp(y + d, 0, h - 1) * w;
        for (int x = 0; x < w; x++)
            blur_y[y * w + x] = kernel[0] * rows[3][x] + kernel[1] * (rows[2][x] + rows[4][x]) +
                                kernel[2] * (rows[1][x] + rows[5][x]) +
                                kernel[3] * (rows[0][x] + rows[6][x]);
    }
    for (int y = 0; y < h; y++) {
        const float *row = blur_y + (size_t)y * w;
        for (int x = 0; x < w; x++) {
            int l1 = clamp(x - 1, 0, w - 1), r1 = clamp(x + 1, 0, w - 1);
            int l2 = clamp(x - 2, 0, w - 1), r2 = clamp(x + 2, 0, w - 1);
            int l3 = clamp(x - 3, 0, w - 1), r3 = clamp(x + 3, 0, w - 1);
            float blur_x = kernel[0] * row[x] + kernel[1] * (row[l1] + row[r1]) +
                           kernel[2] * (row[l2] + row[r2]) + kernel[3] * (row[l3] + row[r3]);
            size_t i = (size_t)y * w + x;
            float sharpen = 2 * gray[i] - blur_x;
            float ratio = sharpen / gray[i];
            for (int c = 0; c < 3; c++) out[c * n + i] = ratio * in[c * stride + i];
        }
    }
}

int main(int argc, char **argv) {
    int w = atoi(argv[1]), h = w;
    // Each colour plane is ROUNDS rows taller than a round's window.
    size_t stride = (size_t)w * (h + ROUNDS), n = (size_t)w * h;
    float *input = malloc(3 * stride * sizeof(float));
    uint64_t r = 12345;
    for (size_t i = 0; i < 3 * stride; i++) {
        r = next(r);
        input[i] = (float)(r % 65535 + 1) / 65535.0f;
    }
    float *gray = malloc(n * sizeof(float)), *blur_y = malloc(n * sizeof(float));
    float *output = malloc(3 * n * sizeof(float));
    // Each output value, in thousandths, cut to a whole number and summed.
    long long checksum = 0;
    for (int round = 0; round < ROUNDS; round++) {
        unsharp(input + (size_t)round * w, stride, w, h, gray, blur_y, output);
        for (size_t i = 0; i < 3 * n; i++) checksum += (long long)(output[i] * 1000.0f);
    }
    printf("%d\n%lld\n", w, checksum);
    free(input), free(gray), free(blur_y), free(output);
    return 0;
}
