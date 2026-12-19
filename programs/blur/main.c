// Blur: soften a square image of bytes 64 times, each pixel with the eight around it.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static void blur(int n, const uint8_t *from, uint8_t *to) {
    for (int y = 1; y < n - 1; y++) {
        for (int x = 1; x < n - 1; x++) {
            int i = y * n + x;
            int sum = from[i - n - 1] + 2 * from[i - n] + from[i - n + 1] +
                      2 * from[i - 1] + 4 * from[i] + 2 * from[i + 1] +
                      from[i + n - 1] + 2 * from[i + n] + from[i + n + 1];
            to[i] = sum / 16;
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
