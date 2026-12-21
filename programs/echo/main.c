// Echo: mix a byte signal with a delayed copy of itself 64 times.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static void echo(int n, const uint8_t *in, uint8_t *out) {
    for (int i = 0; i < n; i++)
        out[i] = i < 4096 ? in[i] : (in[i] + in[i - 4096]) / 2;
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 1048576;
    uint8_t *a = malloc(n), *b = malloc(n);
    uint64_t state = 12345;
    for (int i = 0; i < n; i++) {
        state ^= state << 13;
        state ^= state >> 7;
        state ^= state << 17;
        a[i] = (uint8_t)state;
    }
    for (int i = 0; i < 32; i++) {
        echo(n, a, b);
        echo(n, b, a);
    }
    uint64_t total = 0;
    for (int i = 0; i < n; i++) total += a[i];
    printf("%lu\n", (unsigned long)total);
    free(b);
    free(a);
}
