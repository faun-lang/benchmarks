// Bilateral grid: smooth a gray image but not across its edges, by gathering
// it into a coarse grid of places and brightnesses, blurring the grid and
// reading each pixel back out of it, after Halide's apps/bilateral_grid
// (MIT), over a window of a taller image that moves down a row each round.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define ROUNDS 12
// Pixels across a cell of the grid.
#define S_SIGMA 8
// Cells along the grid's brightness: those a pixel is read from.
#define DEPTH 12

static uint64_t next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static int clampi(int v, int lo, int hi) { return v < lo ? lo : v > hi ? hi : v; }
static float clampf(float v, float lo, float hi) { return v < lo ? lo : v > hi ? hi : v; }
static float lerp(float a, float b, float t) { return a * (1 - t) + b * t; }

// A grid is `gw` by `gh` by DEPTH cells, with two more past each edge for
// the blur, each a sum of brightnesses and a count.
typedef struct {
    int gw, gh;
    float (*cells)[2];
} Grid;

static size_t at(Grid g, int x, int y, int z) {
    return ((size_t)(z + 2) * (g.gh + 4) + y + 2) * (g.gw + 4) + x + 2;
}

// `src` blurred by 1 4 6 4 1 into `dst`, between cells `step` apart, at
// every cell from (x0, y0, z0) up to (x1, y1, z1).
static void blur(Grid src, Grid dst, size_t step, int x0, int x1, int y0, int y1, int z0, int z1) {
    for (int z = z0; z < z1; z++)
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++) {
                size_t i = at(src, x, y, z);
                for (int c = 0; c < 2; c++)
                    dst.cells[i][c] = src.cells[i - 2 * step][c] + src.cells[i - step][c] * 4 +
                                      src.cells[i][c] * 6 + src.cells[i + step][c] * 4 +
                                      src.cells[i + 2 * step][c];
            }
}

// `in`, `w` by `h`, smoothed into `out`, using the grids for scratch.
static void bilateral(const float *in, int w, int h, float r_sigma, Grid hist, Grid bz, Grid bx,
                      Grid by, float *out) {
    int gw = hist.gw, gh = hist.gh;
    memset(hist.cells, 0, (size_t)(gw + 4) * (gh + 4) * (DEPTH + 4) * sizeof *hist.cells);
    // Each cell gathers the S_SIGMA by S_SIGMA pixels around it, those past
    // an edge taking the edge's.
    for (int y = -2; y < gh + 2; y++) {
        for (int x = -2; x < gw + 2; x++) {
            for (int ry = 0; ry < S_SIGMA; ry++) {
                for (int rx = 0; rx < S_SIGMA; rx++) {
                    int px = clampi(x * S_SIGMA + rx - S_SIGMA / 2, 0, w - 1);
                    int py = clampi(y * S_SIGMA + ry - S_SIGMA / 2, 0, h - 1);
                    float val = clampf(in[(size_t)py * w + px], 0, 1);
                    int zi = (int)(val * (1 / r_sigma) + 0.5f);
                    size_t i = at(hist, x, y, zi);
                    hist.cells[i][0] += val;
                    hist.cells[i][1] += 1;
                }
            }
        }
    }
    size_t step_y = gw + 4, step_z = step_y * (gh + 4);
    blur(hist, bz, step_z, -2, gw + 2, -2, gh + 2, 0, DEPTH);
    blur(bz, bx, 1, 0, gw, -2, gh + 2, 0, DEPTH);
    blur(bx, by, step_y, 0, gw, 0, gh, 0, DEPTH);
    // Each pixel is the blurred grid between the eight cells around it.
    for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
            float val = clampf(in[(size_t)y * w + x], 0, 1);
            float zv = val * (1 / r_sigma);
            int zi = (int)zv;
            float zf = zv - zi;
            float xf = (float)(x % S_SIGMA) / S_SIGMA;
            float yf = (float)(y % S_SIGMA) / S_SIGMA;
            int xi = x / S_SIGMA, yi = y / S_SIGMA;
            float result[2];
            for (int c = 0; c < 2; c++) {
                float (*g)[2] = by.cells;
                result[c] = lerp(lerp(lerp(g[at(by, xi, yi, zi)][c], g[at(by, xi + 1, yi, zi)][c], xf),
                                      lerp(g[at(by, xi, yi + 1, zi)][c],
                                           g[at(by, xi + 1, yi + 1, zi)][c], xf),
                                      yf),
                                 lerp(lerp(g[at(by, xi, yi, zi + 1)][c],
                                           g[at(by, xi + 1, yi, zi + 1)][c], xf),
                                      lerp(g[at(by, xi, yi + 1, zi + 1)][c],
                                           g[at(by, xi + 1, yi + 1, zi + 1)][c], xf),
                                      yf),
                                 zf);
            }
            out[(size_t)y * w + x] = result[0] / result[1];
        }
    }
}

static Grid grid(int gw, int gh) {
    Grid g = {gw, gh, calloc((size_t)(gw + 4) * (gh + 4) * (DEPTH + 4), sizeof *g.cells)};
    return g;
}

int main(int argc, char **argv) {
    int w = atoi(argv[1]), h = w;
    // The image is ROUNDS rows taller than a round's window.
    size_t n = (size_t)w * h;
    float *input = malloc((size_t)w * (h + ROUNDS) * sizeof(float));
    uint64_t r = 12345;
    for (size_t i = 0; i < (size_t)w * (h + ROUNDS); i++) {
        r = next(r);
        input[i] = (float)(r % 65535 + 1) / 65535.0f;
    }
    // Cells reach one past the last pixel's, for reading between them.
    int gw = (w - 1) / S_SIGMA + 2, gh = (h - 1) / S_SIGMA + 2;
    Grid hist = grid(gw, gh), bz = grid(gw, gh), bx = grid(gw, gh), by = grid(gw, gh);
    float *output = malloc(n * sizeof(float));
    // Each output value, in millionths, cut to a whole number and summed.
    long long checksum = 0;
    for (int round = 0; round < ROUNDS; round++) {
        bilateral(input + (size_t)round * w, w, h, 0.1f, hist, bz, bx, by, output);
        for (size_t i = 0; i < n; i++) checksum += (long long)(output[i] * 1000000.0f);
    }
    printf("%d\n%lld\n", w, checksum);
    free(input), free(hist.cells), free(bz.cells), free(bx.cells), free(by.cells), free(output);
    return 0;
}
