// NL-means: denoise an image, each pixel the mean of those around it weighted by how alike their patches are.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// Offsets and patches both reach 3 pixels each way: a 7 by 7 window, 7 by 7 patches.
#define RADIUS 3

static uint64_t state = 42;

// SplitMix64.
static uint64_t next(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static int clamp(int i, int n) { return i < 0 ? 0 : i >= n ? n - 1 : i; }

static double pixel(const double *image, int n, int x, int y) {
    return image[clamp(y, n) * n + clamp(x, n)];
}

// Near exp(-distance / 0.7): (1 - distance / 180) to the 256th power, by squaring eight times.
static double weight(double distance) {
    double w = 1 - distance / 180;
    if (w < 0) return 0;
    for (int i = 0; i < 8; i++) w *= w;
    return w;
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 512;
    double *image = malloc(sizeof(double) * n * n);
    for (int y = 0; y < n; y++)
        for (int x = 0; x < n; x++)
            image[y * n + x] = 0.75 * ((double)(x + y) / (2 * n)) +
                               0.25 * ((double)(next() >> 11) / 9007199254740992.0);

    int p = n + 2 * RADIUS;
    double *differences = malloc(sizeof(double) * p * p);
    double *columns = malloc(sizeof(double) * n * p);
    double *sums = calloc(n * n, sizeof(double));
    double *weights = calloc(n * n, sizeof(double));
    for (int dy = -RADIUS; dy <= RADIUS; dy++) {
        for (int dx = -RADIUS; dx <= RADIUS; dx++) {
            for (int y = 0; y < p; y++)
                for (int x = 0; x < p; x++) {
                    double d = pixel(image, n, x - RADIUS, y - RADIUS) -
                               pixel(image, n, x - RADIUS + dx, y - RADIUS + dy);
                    differences[y * p + x] = d * d;
                }
            for (int y = 0; y < n; y++)
                for (int x = 0; x < p; x++) {
                    double sum = 0;
                    for (int t = 0; t <= 2 * RADIUS; t++) sum += differences[(y + t) * p + x];
                    columns[y * p + x] = sum;
                }
            for (int y = 0; y < n; y++)
                for (int x = 0; x < n; x++) {
                    double distance = 0;
                    for (int t = 0; t <= 2 * RADIUS; t++) distance += columns[y * p + x + t];
                    double w = weight(distance);
                    sums[y * n + x] += w * pixel(image, n, x + dx, y + dy);
                    weights[y * n + x] += w;
                }
        }
    }

    long sum = 0;
    for (int i = 0; i < n * n; i++) sum += (long)(sums[i] / weights[i] * 255 + 0.5);
    printf("%ld\n", sum);
    free(image);
    free(differences);
    free(columns);
    free(sums);
    free(weights);
}
