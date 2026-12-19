// Quicksort: sort random numbers in place by recursive quicksort.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static void swap(uint64_t *a, uint64_t *b) {
    uint64_t t = *a;
    *a = *b;
    *b = t;
}

// Hoare's partition around the middle number, then each part sorted.
static void quicksort(uint64_t *numbers, size_t n) {
    if (n < 2) return;
    uint64_t pivot = numbers[(n - 1) / 2];
    size_t i = 0, j = n - 1;
    for (;;) {
        while (numbers[i] < pivot) i++;
        while (numbers[j] > pivot) j--;
        if (i >= j) break;
        swap(&numbers[i++], &numbers[j--]);
    }
    quicksort(numbers, j + 1);
    quicksort(numbers + j + 1, n - j - 1);
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    uint64_t *numbers = malloc(n * sizeof *numbers);
    uint64_t x = 0;
    for (size_t i = 0; i < n; i++)
        numbers[i] = x = x * 6364136223846793005u + 1442695040888963407u;

    quicksort(numbers, n);
    for (size_t i = 1; i < n; i++) {
        if (numbers[i - 1] > numbers[i]) {
            puts("not sorted");
            return 1;
        }
    }
    printf("%llu %llu %llu\n", (unsigned long long)numbers[0],
           (unsigned long long)numbers[n / 2], (unsigned long long)numbers[n - 1]);
    free(numbers);
}
