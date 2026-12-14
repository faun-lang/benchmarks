// Quicksort: sort numbers, and print the smallest, the middle and the largest.
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>

static void swap(uint64_t *a, uint64_t *b) {
    uint64_t held = *a;
    *a = *b;
    *b = held;
}

static void sort(uint64_t *items, size_t length) {
    if (length < 2) return;
    size_t middle = 0;
    for (size_t i = 1; i < length; i++)
        if (items[i] < items[0]) swap(&items[i], &items[++middle]);
    swap(&items[0], &items[middle]);
    sort(items, middle);
    sort(items + middle + 1, length - middle - 1);
}

int main(void) {
    size_t length = 0, capacity = 1024;
    uint64_t *numbers = malloc(capacity * sizeof *numbers);
    while (scanf("%" SCNu64, &numbers[length]) == 1)
        if (++length == capacity) numbers = realloc(numbers, (capacity *= 2) * sizeof *numbers);
    if (length == 0) return 1;
    sort(numbers, length);
    printf("%" PRIu64 "\n", numbers[0]);
    printf("%" PRIu64 "\n", numbers[length / 2]);
    printf("%" PRIu64 "\n", numbers[length - 1]);
    free(numbers);
    return 0;
}
