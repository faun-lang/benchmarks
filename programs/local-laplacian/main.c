// Local Laplacian: bring out an image's detail with Laplacian pyramids at eight intensity levels.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define LEVELS 8
#define DEPTH 8

static uint64_t state = 42;

// SplitMix64.
static uint64_t next(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static int clamp(int i, int n) { return i < 0 ? 0 : i >= n ? n - 1 : i; }

// The other coarse pixel that fine pixel `i` lies between: the next for an odd `i`, the one before for an even one.
static int far(int i) { return i % 2 ? i / 2 + 1 : i / 2 - 1; }

// An image `n` across, filtered by [1 3 3 1] / 8 down its columns and then along its rows, keeping every other pixel.
static double *downsample(const double *f, int n) {
    int m = (n + 1) / 2;
    double *rows = malloc(sizeof(double) * m * n);
    for (int y = 0; y < m; y++)
        for (int x = 0; x < n; x++)
            rows[y * n + x] = (f[clamp(2 * y - 1, n) * n + x] +
                               3 * (f[clamp(2 * y, n) * n + x] + f[clamp(2 * y + 1, n) * n + x]) +
                               f[clamp(2 * y + 2, n) * n + x]) / 8;
    double *out = malloc(sizeof(double) * m * m);
    for (int y = 0; y < m; y++)
        for (int x = 0; x < m; x++)
            out[y * m + x] = (rows[y * n + clamp(2 * x - 1, n)] +
                              3 * (rows[y * n + clamp(2 * x, n)] + rows[y * n + clamp(2 * x + 1, n)]) +
                              rows[y * n + clamp(2 * x + 2, n)]) / 8;
    free(rows);
    return out;
}

// An image `m` across, stretched to `n` across along its rows and then down its columns.
static double *upsample(const double *c, int m, int n) {
    double *rows = malloc(sizeof(double) * n * m);
    for (int y = 0; y < m; y++)
        for (int x = 0; x < n; x++)
            rows[y * n + x] = 0.75 * c[y * m + x / 2] + 0.25 * c[y * m + clamp(far(x), m)];
    double *out = malloc(sizeof(double) * n * n);
    for (int y = 0; y < n; y++)
        for (int x = 0; x < n; x++)
            out[y * n + x] = 0.75 * rows[y / 2 * n + x] + 0.25 * rows[clamp(far(y), m) * n + x];
    free(rows);
    return out;
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 1024;
    int sizes[DEPTH];
    sizes[0] = n;
    for (int j = 1; j < DEPTH; j++) sizes[j] = (sizes[j - 1] + 1) / 2;

    double *gray = malloc(sizeof(double) * n * n);
    for (int y = 0; y < n; y++)
        for (int x = 0; x < n; x++)
            gray[y * n + x] = 0.75 * ((double)(x + y) / (2 * n)) +
                              0.25 * ((double)(next() >> 11) / 9007199254740992.0);

    int span = 256 * (LEVELS - 1);
    double *remap = malloc(sizeof(double) * (2 * span + 1));
    for (int i = 0; i <= 2 * span; i++) {
        double t = (double)(i - span) / 256;
        remap[i] = t / (1 + t * t) / (LEVELS - 1);
    }

    double *input[DEPTH], *output[DEPTH];
    input[0] = gray;
    for (int j = 1; j < DEPTH; j++) input[j] = downsample(input[j - 1], sizes[j - 1]);
    for (int j = 0; j < DEPTH; j++) output[j] = calloc(sizes[j] * sizes[j], sizeof(double));

    for (int k = 0; k < LEVELS; k++) {
        double *g = malloc(sizeof(double) * n * n);
        for (int i = 0; i < n * n; i++)
            g[i] = gray[i] + remap[(int)(gray[i] * (LEVELS - 1) * 256) + 256 * (LEVELS - 1 - k)];
        for (int j = 0; j < DEPTH; j++) {
            double *coarse = NULL, *up = NULL;
            if (j + 1 < DEPTH) {
                coarse = downsample(g, sizes[j]);
                up = upsample(coarse, sizes[j + 1], sizes[j]);
            }
            for (int i = 0; i < sizes[j] * sizes[j]; i++) {
                double detail = up ? g[i] - up[i] : g[i];
                double level = input[j][i] * (LEVELS - 1);
                int low = (int)level;
                if (low > LEVELS - 2) low = LEVELS - 2;
                double above = level - low;
                if (k == low)
                    output[j][i] += (1 - above) * detail;
                else if (k == low + 1)
                    output[j][i] += above * detail;
            }
            free(g);
            free(up);
            g = coarse;
        }
    }

    for (int j = DEPTH - 2; j >= 0; j--) {
        double *up = upsample(output[j + 1], sizes[j + 1], sizes[j]);
        for (int i = 0; i < sizes[j] * sizes[j]; i++) output[j][i] += up[i];
        free(up);
    }

    long sum = 0;
    for (int i = 0; i < n * n; i++) {
        double v = output[0][i] < 0 ? 0 : output[0][i] > 1 ? 1 : output[0][i];
        sum += (long)(v * 255 + 0.5);
    }
    printf("%ld\n", sum);
    for (int j = 0; j < DEPTH; j++) {
        free(input[j]);
        free(output[j]);
    }
    free(remap);
}
