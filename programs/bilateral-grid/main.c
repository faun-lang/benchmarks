// Bilateral grid: smooth an image but not its edges, through a coarse grid of its pixels by place and intensity.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

enum { CELL = 8, LEVELS = 16, DEPTH = 256 / LEVELS + 1 };

static uint64_t state = 42;

// SplitMix64.
static uint64_t next(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// Each cell of `from` with its neighbours along one axis, weighted 1 4 6 4 1,
// into `to`. Neighbours along the axis are `stride` apart and it is `extent`
// long; cells past its ends count as zero.
static void blur(const double *from, double *to, int cells, int stride, int extent) {
    static const double weights[] = {1, 4, 6, 4, 1};
    for (int i = 0; i < cells; i++) {
        int at = i / stride % extent;
        double sum = 0;
        for (int k = -2; k <= 2; k++) {
            if (at + k >= 0 && at + k < extent) sum += weights[k + 2] * from[i + k * stride];
        }
        to[i] = sum;
    }
}

// Blurs `grid` along intensity, across and down into `blurred`, overwriting
// `grid` on the way.
static void blur_grid(double *grid, double *blurred, int width) {
    int cells = width * width * DEPTH;
    blur(grid, blurred, cells, 1, DEPTH);
    blur(blurred, grid, cells, DEPTH, width);
    blur(grid, blurred, cells, DEPTH * width, width);
}

static double lerp(double a, double b, double t) { return a + (b - a) * t; }

// The grid at pixel (x, y) of intensity k, between the eight cells around it.
static double sample(const double *grid, int width, int x, int y, int k) {
    int i = ((y / CELL) * width + x / CELL) * DEPTH + k / LEVELS;
    int across = DEPTH, down = width * DEPTH;
    double tx = (double)(x % CELL) / CELL;
    double ty = (double)(y % CELL) / CELL;
    double tz = (double)(k % LEVELS) / LEVELS;
    double low = lerp(lerp(grid[i], grid[i + across], tx), lerp(grid[i + down], grid[i + down + across], tx), ty);
    i++;
    double high = lerp(lerp(grid[i], grid[i + across], tx), lerp(grid[i + down], grid[i + down + across], tx), ty);
    return lerp(low, high, tz);
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 1024;
    uint8_t *image = malloc((size_t)n * n);
    for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
            int square = (x / 32 + y / 32) % 2 * 128;
            int value = (x + y) * 96 / n + square + (int)(next() >> 59) - 16;
            image[y * n + x] = value < 0 ? 0 : value > 255 ? 255 : value;
        }
    }

    int width = n / CELL + 2;
    int cells = width * width * DEPTH;
    double *sums = calloc(cells, sizeof(double));
    double *counts = calloc(cells, sizeof(double));
    double *blurred_sums = malloc(cells * sizeof(double));
    double *blurred_counts = malloc(cells * sizeof(double));
    for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
            int k = image[y * n + x];
            int i = (((y + CELL / 2) / CELL) * width + (x + CELL / 2) / CELL) * DEPTH + (k + LEVELS / 2) / LEVELS;
            sums[i] += k;
            counts[i] += 1;
        }
    }
    blur_grid(sums, blurred_sums, width);
    blur_grid(counts, blurred_counts, width);

    long total = 0, change = 0;
    for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
            int k = image[y * n + x];
            double smoothed = sample(blurred_sums, width, x, y, k) / sample(blurred_counts, width, x, y, k);
            int rounded = (int)(smoothed + 0.5);
            total += rounded;
            change += labs(rounded - k);
        }
    }
    printf("%ld %ld\n", total, change);
    free(image);
    free(sums);
    free(counts);
    free(blurred_sums);
    free(blurred_counts);
}
