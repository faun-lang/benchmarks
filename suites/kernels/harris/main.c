// Harris: the Harris corner response of a colour image, after Halide's
// apps/harris (MIT), over a window of a taller image that moves down a row
// each round.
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

// The sum of the nine values of `f`, `w` wide, around (x, y).
static float sum3x3(const float *f, int w, int x, int y) {
    const float *above = f + (size_t)(y - 1) * w, *row = f + (size_t)y * w,
                *below = f + (size_t)(y + 1) * w;
    return above[x - 1] + row[x - 1] + below[x - 1] + above[x] + row[x] + below[x] +
           above[x + 1] + row[x + 1] + below[x + 1];
}

// The response at each pixel three in from the edge of the colour planes
// `in`, each `w` by `h` and `stride` apart, into `out`, using the rest for
// scratch.
static void harris(const float *in, size_t stride, int w, int h, float *gray, float *ixx,
                   float *iyy, float *ixy, float *out) {
    size_t n = (size_t)w * h;
    for (size_t i = 0; i < n; i++)
        gray[i] = 0.299f * in[i] + 0.587f * in[stride + i] + 0.114f * in[2 * stride + i];
    for (int y = 1; y < h - 1; y++) {
        const float *above = gray + (size_t)(y - 1) * w, *row = gray + (size_t)y * w,
                    *below = gray + (size_t)(y + 1) * w;
        for (int x = 1; x < w - 1; x++) {
            float iy = above[x - 1] * (-1.0f / 12) + below[x - 1] * (1.0f / 12) +
                       above[x] * (-2.0f / 12) + below[x] * (2.0f / 12) +
                       above[x + 1] * (-1.0f / 12) + below[x + 1] * (1.0f / 12);
            float ix = above[x - 1] * (-1.0f / 12) + above[x + 1] * (1.0f / 12) +
                       row[x - 1] * (-2.0f / 12) + row[x + 1] * (2.0f / 12) +
                       below[x - 1] * (-1.0f / 12) + below[x + 1] * (1.0f / 12);
            size_t i = (size_t)y * w + x;
            ixx[i] = ix * ix;
            iyy[i] = iy * iy;
            ixy[i] = ix * iy;
        }
    }
    for (int y = 3; y < h - 3; y++) {
        for (int x = 3; x < w - 3; x++) {
            float sxx = sum3x3(ixx, w, x, y), syy = sum3x3(iyy, w, x, y),
                  sxy = sum3x3(ixy, w, x, y);
            float det = sxx * syy - sxy * sxy;
            float trace = sxx + syy;
            out[(size_t)y * w + x] = det - 0.04f * trace * trace;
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
    float *gray = malloc(n * sizeof(float));
    float *ixx = malloc(n * sizeof(float)), *iyy = malloc(n * sizeof(float)),
          *ixy = malloc(n * sizeof(float));
    float *output = malloc(n * sizeof(float));
    // Each response inside the border, in millionths, cut to a whole number
    // and summed.
    long long checksum = 0;
    for (int round = 0; round < ROUNDS; round++) {
        harris(input + (size_t)round * w, stride, w, h, gray, ixx, iyy, ixy, output);
        for (int y = 3; y < h - 3; y++)
            for (int x = 3; x < w - 3; x++)
                checksum += (long long)(output[(size_t)y * w + x] * 1000000.0f);
    }
    printf("%d\n%lld\n", w, checksum);
    free(input), free(gray), free(ixx), free(iyy), free(ixy), free(output);
    return 0;
}
