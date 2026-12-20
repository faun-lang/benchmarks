// Iterators: filter and map a long sequence of numbers, and sum what is left.
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>

static uint64_t mix(uint64_t i) {
    uint64_t z = i + 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: iterators N\n");
        return 2;
    }
    uint64_t n = strtoull(argv[1], NULL, 10);
    uint64_t count = 0, sum = 0, largest = 0;
    for (uint64_t round = 0; round < 10; round++) {
        uint64_t kept = 0;
        for (uint64_t i = round * n; i < round * n + n; i++) {
            uint64_t a = mix(i) % 1000;
            if (a % 3 == 0) continue;
            uint64_t b = a * a;
            uint64_t k = kept++;
            if (k % 2 != 0) continue;
            uint64_t c = b + k;
            count++;
            sum += c;
            if (c > largest) largest = c;
        }
    }
    printf("count %" PRIu64 "\nsum %" PRIu64 "\nlargest %" PRIu64 "\n", count, sum, largest);
    return 0;
}
