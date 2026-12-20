// Sort shapes: sort random, repetitive, ascending and descending numbers with the library's sort.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

enum Shape { RANDOM, DUPLICATES, ASCENDING, DESCENDING };

static void fill(uint64_t *numbers, size_t n, enum Shape shape) {
    uint64_t seed = 42;
    for (size_t i = 0; i < n; i++) {
        seed = seed * 48271 % 2147483647;
        switch (shape) {
        case RANDOM: numbers[i] = seed; break;
        case DUPLICATES: numbers[i] = seed % 7; break;
        case ASCENDING: numbers[i] = i; break;
        case DESCENDING: numbers[i] = n - i; break;
        }
    }
}

static int compare(const void *a, const void *b) {
    uint64_t x = *(const uint64_t *)a, y = *(const uint64_t *)b;
    return (x > y) - (x < y);
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? atol(argv[1]) : 1000;
    uint64_t *numbers = malloc(n * sizeof *numbers);
    for (enum Shape shape = RANDOM; shape <= DESCENDING; shape++) {
        fill(numbers, n, shape);
        qsort(numbers, n, sizeof *numbers, compare);
        uint64_t checksum = 0;
        for (size_t i = 0; i < n; i++) checksum += numbers[i] * (i + 1);
        printf("%llu\n", (unsigned long long)checksum);
    }
    free(numbers);
}
