// Push: push records onto an array, keeping the place of every 64th.
// A C translation of Goose's bench/cpp/push.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    int32_t key, val;
} Item;

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: push SIZE\n");
        return 2;
    }
    long long n = strtoll(argv[1], NULL, 10);
    Item *items = NULL;
    size_t items_room = 0;
    size_t items_len = 0;
    // An array's items move when it grows, so a mark is an index.
    size_t *marks = NULL;
    size_t marks_len = 0, marks_room = 0;
    uint64_t r = 12345;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        if (items_len == items_room) {
            items_room = items_room ? items_room * 2 : 16;
            items = realloc(items, items_room * sizeof *items);
        }
        items[items_len++] = (Item){(int32_t)(r % 1000000), (int32_t)(i % 97)};
        if (i % 64 == 0) {
            if (marks_len == marks_room) {
                marks_room = marks_room ? marks_room * 2 : 16;
                marks = realloc(marks, marks_room * sizeof *marks);
            }
            marks[marks_len++] = items_len - 1;
        }
    }
    long long total = 0, marked = 0;
    for (size_t i = 0; i < items_len; i++) total += items[i].key;
    for (size_t i = 0; i < marks_len; i++) marked += items[marks[i]].val;
    printf("%zu\n%zu\n%lld\n%lld\n", items_len, marks_len, total, marked);
    free(items);
    free(marks);
    return 0;
}
