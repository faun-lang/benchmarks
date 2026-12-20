// Camera pipe: turn a generated Bayer raw image into sharpened 8-bit colour.
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// The colour matrix at 3700 K in Q8.8, each row's offset last.
static const int matrix[3][4] = {
    {548, -103, 7, -10220},
    {-96, 373, 61, -7254},
    {-30, -260, 882, -5562},
};

static uint64_t next_random(uint64_t *state) {
    uint64_t z = *state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// Smooth gradients in tiles, mosaiced green-red over blue-green, with noise and hot pixels.
static uint16_t *generate(int n) {
    uint16_t *raw = malloc((size_t)n * n * sizeof *raw);
    uint64_t state = 0;
    for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
            int base;
            if (x % 2 == y % 2) base = 32 + 768 * y / n;
            else if (y % 2 == 0) base = 32 + 768 * x / n;
            else base = 32 + 384 * (x + y) / n;
            if ((x / 32 + y / 32) % 2 == 1) base += 160;
            uint64_t r = next_random(&state);
            raw[y * n + x] = r >> 54 == 0 ? 1023 : base + (int)(r & 63);
        }
    }
    return raw;
}

static int max(int a, int b) { return a > b ? a : b; }

static int min(int a, int b) { return a < b ? a : b; }

static int avg(int a, int b) { return (a + b + 1) / 2; }

// Each raw pixel no brighter than the brightest of its four neighbours of the same colour.
static int suppressed(const uint16_t *raw, int n, int x, int y) {
    int i = y * n + x;
    int brightest = max(max(raw[i - 2], raw[i + 2]), max(raw[i - 2 * n], raw[i + 2 * n]));
    return min(raw[i], brightest);
}

// Green at red or blue sites, along whichever direction changes least.
static int green(int along, int along_next, int across, int across_next) {
    if (abs(across - across_next) < abs(along - along_next)) return avg(across, across_next);
    return avg(along, along_next);
}

static uint8_t curve[1024];

// Gamma 2 and contrast 50, for black at 25 and white at 1023.
static void make_curve(void) {
    double b = 2 - sqrt(2.0), a = 2 - 2 * b;
    for (int v = 0; v < 1024; v++) {
        if (v <= 25) {
            curve[v] = 0;
            continue;
        }
        double g = sqrt((v - 25) / 998.0), z;
        if (g > 0.5) {
            double h = 1 - g;
            z = 1 - (a * h * h + b * h);
        } else {
            z = a * g * g + b * g;
        }
        curve[v] = (uint8_t)(z * 255 + 0.5);
    }
}

// Colour-correct a demosaiced pixel and look each channel up in the curve.
static void put(uint8_t *out, int r, int g, int b) {
    for (int c = 0; c < 3; c++) {
        const int *row = matrix[c];
        int v = (row[3] + row[0] * r + row[1] * g + row[2] * b) >> 8;
        out[c] = curve[min(max(v, 0), 1023)];
    }
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 1024;
    uint16_t *raw = generate(n);

    int p = (n - 4) / 2;
    size_t plane = (size_t)p * p * sizeof(uint16_t);
    uint16_t *gr = malloc(plane), *rr = malloc(plane), *bb = malloc(plane), *gb = malloc(plane);
    for (int y = 0; y < p; y++) {
        for (int x = 0; x < p; x++) {
            int i = y * p + x, rx = 2 * x + 2, ry = 2 * y + 2;
            gr[i] = suppressed(raw, n, rx, ry);
            rr[i] = suppressed(raw, n, rx + 1, ry);
            bb[i] = suppressed(raw, n, rx, ry + 1);
            gb[i] = suppressed(raw, n, rx + 1, ry + 1);
        }
    }

    uint16_t *g_r = calloc((size_t)p * p, sizeof *g_r), *g_b = calloc((size_t)p * p, sizeof *g_b);
    for (int y = 1; y < p - 1; y++) {
        for (int x = 1; x < p - 1; x++) {
            int i = y * p + x;
            g_r[i] = green(gb[i - p], gb[i], gr[i + 1], gr[i]);
            g_b[i] = green(gr[i + p], gr[i], gb[i - 1], gb[i]);
        }
    }

    make_curve();
    int m = n - 12;
    uint8_t *image = malloc((size_t)m * m * 3);
    for (int y = 2; y < p - 2; y++) {
        for (int x = 2; x < p - 2; x++) {
            int i = y * p + x;
            int r_gr = gr[i] - avg(g_r[i], g_r[i - 1]) + avg(rr[i - 1], rr[i]);
            int b_gr = gr[i] - avg(g_b[i], g_b[i - p]) + avg(bb[i], bb[i - p]);
            int r_gb = gb[i] - avg(g_r[i], g_r[i + p]) + avg(rr[i], rr[i + p]);
            int b_gb = gb[i] - avg(g_b[i], g_b[i + 1]) + avg(bb[i], bb[i + 1]);

            int down_left = i + p - 1;
            int r_b = g_b[i] - avg(g_r[i], g_r[down_left]) + avg(rr[i], rr[down_left]);
            if (abs(rr[i] - rr[down_left]) >= abs(rr[i - 1] - rr[i + p]))
                r_b = g_b[i] - avg(g_r[i - 1], g_r[i + p]) + avg(rr[i - 1], rr[i + p]);
            int up_right = i - p + 1;
            int b_r = g_r[i] - avg(g_b[i], g_b[up_right]) + avg(bb[i], bb[up_right]);
            if (abs(bb[i] - bb[up_right]) >= abs(bb[i + 1] - bb[i - p]))
                b_r = g_r[i] - avg(g_b[i + 1], g_b[i - p]) + avg(bb[i + 1], bb[i - p]);

            uint8_t *out = image + ((size_t)(2 * y - 4) * m + 2 * x - 4) * 3;
            put(out, r_gr, gr[i], b_gr);
            put(out + 3, rr[i], g_r[i], b_r);
            put(out + 3 * m, r_b, g_b[i], bb[i]);
            put(out + 3 * m + 3, r_gb, gb[i], b_gb);
        }
    }

    // Sharpen by the image less its [1 2 1] blur, and sum and hash what comes out.
    uint64_t sums[3] = {0, 0, 0}, hash = 0xcbf29ce484222325;
    for (int y = 1; y < m - 1; y++) {
        for (int x = 1; x < m - 1; x++) {
            for (int c = 0; c < 3; c++) {
                const uint8_t *at = image + ((size_t)y * m + x) * 3 + c;
                int blurred[3];
                for (int d = -1; d <= 1; d++)
                    blurred[d + 1] = avg(avg(at[3 * (d - m)], at[3 * (d + m)]), at[3 * d]);
                int unsharp = avg(avg(blurred[0], blurred[2]), blurred[1]);
                int v = min(max(2 * at[0] - unsharp, 0), 255);
                sums[c] += v;
                hash = (hash ^ v) * 0x100000001b3;
            }
        }
    }
    printf("%llu %llu %llu\n", (unsigned long long)sums[0], (unsigned long long)sums[1],
           (unsigned long long)sums[2]);
    printf("%llu\n", (unsigned long long)hash);
    free(raw);
    free(gr);
    free(rr);
    free(bb);
    free(gb);
    free(g_r);
    free(g_b);
    free(image);
    return 0;
}
