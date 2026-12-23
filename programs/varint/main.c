// Varint: write signed numbers as ZigZag varints and read them back.
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv) {
    long n = argc > 1 ? atol(argv[1]) : 1000;
    unsigned char *bytes = malloc(5 * n);
    if (!bytes) return 1;
    long state = 1, length = 0;
    for (long i = 0; i < n; ++i) {
        state = state * 48271 % 2147483647;
        long width = 1L << (1 + state % 31);
        long x = state % width - width / 2;
        long value = x >= 0 ? 2 * x : -2 * x - 1;
        while (value >= 128) {
            bytes[length++] = (value & 127) | 128;
            value >>= 7;
        }
        bytes[length++] = value;
    }

    long total = 0, byte_sum = 0, value = 0, shift = 0;
    for (long i = 0; i < length; ++i) {
        unsigned char byte = bytes[i];
        byte_sum += byte;
        value |= (long)(byte & 127) << shift;
        if (byte < 128) {
            total += (value & 1) ? -(value / 2) - 1 : value / 2;
            shift = value = 0;
        } else {
            shift += 7;
        }
    }
    printf("%ld %ld %ld\n", length, byte_sum, total);
    free(bytes);
}
