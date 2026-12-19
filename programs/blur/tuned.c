// Blur: soften a square image of bytes 64 times, each pixel with the eight around it, a row at a time.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// `restrict` tells the compiler the rows do not overlap, so it vectorizes the inner loop.
static void blur(int n, const uint8_t *restrict from, uint8_t *restrict to) {
    for (int y = 1; y < n - 1; y++) {
        const uint8_t *above = from + (y - 1) * n, *row = above + n, *below = row + n;
        uint8_t *out = to + y * n;
        for (int x = 1; x < n - 1; x++) {
            int sum = above[x - 1] + 2 * above[x] + above[x + 1] +
                      2 * row[x - 1] + 4 * row[x] + 2 * row[x + 1] +
                      below[x - 1] + 2 * below[x] + below[x + 1];
            out[x] = sum / 16;
        }
    }
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 1024;
    uint8_t *a = malloc((size_t)n * n);
    uint8_t *b = calloc((size_t)n * n, 1);
    uint64_t random = 12345;
    for (int i = 0; i < n * n; i++) {
        random ^= random << 13;
        random ^= random >> 7;
        random ^= random << 17;
        a[i] = random % 256;
    }
    for (int pass = 0; pass < 32; pass++) {
        blur(n, a, b);
        blur(n, b, a);
    }
    long total = 0;
    for (int i = 0; i < n * n; i++) total += a[i];
    printf("%ld\n", total);
    free(a);
    free(b);
}
