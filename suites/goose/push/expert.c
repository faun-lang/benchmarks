// Push: push records onto an array reserved for them, keeping the place of every 64th.
// Goose's bench/cpp/push.cpp, VARIANT 1, in C (Apache-2.0): see the suite's README for what differs.
// Growth while holding element pointers: see bench/goose/push.goose. A
// vector's elements move on every reallocation, so the marks have to be
// indices unless the container is chosen for pointer stability.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static inline uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static inline uint64_t xs_mod(uint64_t x, uint64_t k) { return x % k; }

static inline void emit(long long v) { printf("%lld\n", v); }

typedef struct { int32_t key, val; } Item;

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: push SIZE\n");
        return 2;
    }
    uint64_t r = 12345;
    long long total = 0, mt = 0, nitems = 0, nmarks = 0;
    Item *items = NULL;
    size_t items_size = 0, items_cap = 0;
    items_cap = (size_t)n;
    items = malloc(items_cap * sizeof *items);
    size_t *marks = NULL;
    size_t marks_size = 0, marks_cap = 0;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        if (items_size == items_cap) {
            items_cap = items_cap ? items_cap * 2 : 1;
            items = realloc(items, items_cap * sizeof *items);
        }
        items[items_size++] = (Item){(int32_t)xs_mod(r, 1000000), (int32_t)(i % 97)};
        if (i % 64 == 0) {
            if (marks_size == marks_cap) {
                marks_cap = marks_cap ? marks_cap * 2 : 1;
                marks = realloc(marks, marks_cap * sizeof *marks);
            }
            marks[marks_size++] = items_size - 1;
        }
    }
    for (size_t i = 0; i < items_size; i++) total += items[i].key;
    for (size_t i = 0; i < marks_size; i++) mt += items[marks[i]].val;
    nitems = (long long)items_size;
    nmarks = (long long)marks_size;
    emit(nitems);
    emit(nmarks);
    emit(total);
    emit(mt);
    free(items);
    free(marks);
    return 0;
}
