// Max filter: the brightest value within a circle of radius 26 around each
// pixel of a colour image, after Halide's apps/max_filter (MIT), over a
// window of a taller image that moves down a row each round.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define ROUNDS 2
#define RADIUS 26
// The halvings of the tallest column a pixel looks along: ceil(log2(RADIUS)) + 1.
#define SLICES 6

static uint64_t next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static int clamp(int v, int lo, int hi) { return v < lo ? lo : v > hi ? hi : v; }
static float max(float a, float b) { return a > b ? a : b; }

// The plane `in`, `w` by `h`, filtered into `out`. `slices` holds SLICES
// planes, each `w` wide, from RADIUS + 1 rows above the image to its last
// row; slice t holds the brightest of each 2^t rows going down.
static void max_filter(const float *in, int w, int h, float *slices, float *out) {
    int rows = h + RADIUS + 1;
    for (int y = -RADIUS - 1; y < h; y++)
        for (int x = 0; x < w; x++)
            slices[(y + RADIUS + 1) * w + x] = in[clamp(y, 0, h - 1) * w + x];
    for (int t = 1; t < SLICES; t++) {
        const float *last = slices + (size_t)(t - 1) * rows * w;
        float *slice = slices + (size_t)t * rows * w;
        for (int y = -RADIUS - 1; y < h; y++) {
            // Rows past the last are the last, in every slice.
            int below = y + (1 << (t - 1));
            if (below > h - 1) below = h - 1;
            for (int x = 0; x < w; x++)
                slice[(y + RADIUS + 1) * w + x] =
                    max(last[(y + RADIUS + 1) * w + x], last[(below + RADIUS + 1) * w + x]);
        }
    }
    // For each column across the circle: the rows above and below the pixel
    // to read, and the slice to read them from, which together span the
    // circle's height there.
    int first[2 * RADIUS + 1], second[2 * RADIUS + 1], slice_of[2 * RADIUS + 1];
    for (int dx = -RADIUS; dx <= RADIUS; dx++) {
        int height = 0;
        for (int dy = 0; dy <= RADIUS; dy++)
            if (dx * dx + dy * dy < (RADIUS + 0.25f) * (RADIUS + 0.25f)) height++;
        int t = clamp(height, 0, RADIUS + 1);
        // floor(log2(2t + 1))
        int slice = 0;
        while (2 << slice <= 2 * t + 1) slice++;
        slice = clamp(slice, 0, SLICES);
        first[dx + RADIUS] = -t;
        second[dx + RADIUS] = t + 1 - clamp(1 << slice, 0, 2 * RADIUS);
        slice_of[dx + RADIUS] = slice;
    }
    for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
            float best = 0;
            for (int dx = -RADIUS; dx <= RADIUS; dx++) {
                const float *slice = slices + (size_t)slice_of[dx + RADIUS] * rows * w;
                int column = clamp(x + dx, 0, w - 1);
                float a = slice[(y + first[dx + RADIUS] + RADIUS + 1) * w + column];
                float b = slice[(y + second[dx + RADIUS] + RADIUS + 1) * w + column];
                best = max(best, max(a, b));
            }
            out[y * w + x] = best;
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
    float *slices = malloc((size_t)SLICES * (h + RADIUS + 1) * w * sizeof(float));
    float *output = malloc(n * sizeof(float));
    // The sum of every output value, in 65535ths, cut to a whole number.
    long long checksum = 0;
    for (int round = 0; round < ROUNDS; round++) {
        for (int c = 0; c < 3; c++) {
            max_filter(input + c * stride + (size_t)round * w, w, h, slices, output);
            for (size_t i = 0; i < n; i++) checksum += (long long)(output[i] * 65535.0f);
        }
    }
    printf("%d\n%lld\n", w, checksum);
    free(input), free(slices), free(output);
    return 0;
}
