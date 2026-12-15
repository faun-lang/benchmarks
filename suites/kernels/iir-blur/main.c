// IIR blur: blur a colour image by a first-order recursive filter run down
// and back up its columns, then its rows, after Halide's apps/iir_blur (MIT),
// over a window of a taller image that moves down a row each round.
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

// The plane `in`, `w` by `h`, blurred down its columns into `blur` and
// written transposed into `out`, `h` by `w`.
static void blur_cols_transpose(const float *in, int w, int h, float alpha, float *blur,
                                float *out) {
    for (int x = 0; x < w; x++) blur[x] = in[x];
    for (int y = 1; y < h; y++)
        for (int x = 0; x < w; x++)
            blur[y * w + x] = (1 - alpha) * blur[(y - 1) * w + x] + alpha * in[y * w + x];
    for (int y = h - 2; y >= 0; y--)
        for (int x = 0; x < w; x++)
            blur[y * w + x] = (1 - alpha) * blur[(y + 1) * w + x] + alpha * blur[y * w + x];
    for (int y = 0; y < h; y++)
        for (int x = 0; x < w; x++) out[x * h + y] = blur[y * w + x];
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
    float *blur = malloc(n * sizeof(float)), *across = malloc(n * sizeof(float));
    float *output = malloc(n * sizeof(float));
    const float alpha = 0.5f;
    // Each output value, in millionths, cut to a whole number and summed.
    long long checksum = 0;
    for (int round = 0; round < ROUNDS; round++) {
        for (int c = 0; c < 3; c++) {
            const float *plane = input + c * stride + (size_t)round * w;
            blur_cols_transpose(plane, w, h, alpha, blur, across);
            blur_cols_transpose(across, h, w, alpha, blur, output);
            for (size_t i = 0; i < n; i++) checksum += (long long)(output[i] * 1000000.0f);
        }
    }
    printf("%d\n%lld\n", w, checksum);
    free(input), free(blur), free(across), free(output);
    return 0;
}
