// Datalog: compute the transitive closure of a random graph by semi-naive evaluation.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define BLOCK 64

static uint64_t state;

static uint64_t mix(uint64_t z) {
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static uint64_t next(void) {
    state += 0x9e3779b97f4a7c15;
    return mix(state);
}

// C has no hash map, so the program has two tables of its own, open
// addressing with linear probing, doubled when half full. A pair (x, y) is
// kept as the number x * 2^32 + y, and EMPTY is no pair's.
#define EMPTY UINT64_MAX

typedef struct {
    uint64_t *slots;
    size_t capacity, count;
} Set;

static uint64_t *slot(const Set *set, uint64_t pair) {
    size_t mask = set->capacity - 1;
    size_t i = mix(pair) & mask;
    while (set->slots[i] != EMPTY && set->slots[i] != pair) i = (i + 1) & mask;
    return &set->slots[i];
}

static void set_init(Set *set, size_t capacity) {
    set->slots = malloc(capacity * sizeof *set->slots);
    memset(set->slots, 0xff, capacity * sizeof *set->slots);
    set->capacity = capacity;
    set->count = 0;
}

// Whether the pair was new.
static int insert(Set *set, uint64_t pair) {
    if (2 * (set->count + 1) > set->capacity) {
        Set old = *set;
        set_init(set, 2 * old.capacity);
        for (size_t i = 0; i < old.capacity; i++) {
            if (old.slots[i] != EMPTY) *slot(set, old.slots[i]) = old.slots[i];
        }
        set->count = old.count;
        free(old.slots);
    }
    uint64_t *found = slot(set, pair);
    if (*found == pair) return 0;
    *found = pair;
    set->count++;
    return 1;
}

// The index from a node to its successors.
typedef struct {
    uint64_t node; // EMPTY in an empty slot
    uint32_t *successors;
    size_t length, capacity;
} Entry;

typedef struct {
    Entry *slots;
    size_t capacity, count;
} Index;

static Entry *entry(const Index *index, uint64_t node) {
    size_t mask = index->capacity - 1;
    size_t i = mix(node) & mask;
    while (index->slots[i].node != EMPTY && index->slots[i].node != node) i = (i + 1) & mask;
    return &index->slots[i];
}

static void index_init(Index *index, size_t capacity) {
    index->slots = calloc(capacity, sizeof *index->slots);
    for (size_t i = 0; i < capacity; i++) index->slots[i].node = EMPTY;
    index->capacity = capacity;
    index->count = 0;
}

static void add_edge(Index *index, uint32_t from, uint32_t to) {
    if (2 * (index->count + 1) > index->capacity) {
        Index old = *index;
        index_init(index, 2 * old.capacity);
        for (size_t i = 0; i < old.capacity; i++) {
            if (old.slots[i].node != EMPTY) *entry(index, old.slots[i].node) = old.slots[i];
        }
        index->count = old.count;
        free(old.slots);
    }
    Entry *e = entry(index, from);
    if (e->node == EMPTY) {
        e->node = from;
        index->count++;
    }
    if (e->length == e->capacity) {
        e->capacity = e->capacity ? 2 * e->capacity : 4;
        e->successors = realloc(e->successors, e->capacity * sizeof *e->successors);
    }
    e->successors[e->length++] = to;
}

typedef struct {
    uint64_t *pairs;
    size_t length, capacity;
} Pairs;

static void push(Pairs *list, uint64_t pair) {
    if (list->length == list->capacity) {
        list->capacity = list->capacity ? 2 * list->capacity : 1024;
        list->pairs = realloc(list->pairs, list->capacity * sizeof *list->pairs);
    }
    list->pairs[list->length++] = pair;
}

int main(int argc, char **argv) {
    uint32_t n = argc > 1 ? strtoul(argv[1], NULL, 10) : 1000;
    Set path;
    set_init(&path, 1024);
    Index edge;
    index_init(&edge, 1024);
    Pairs delta = {0};
    uint64_t checksum = 0;
    for (uint32_t x = 0; x < n; x++) {
        uint32_t start = x / BLOCK * BLOCK, size = n - start < BLOCK ? n - start : BLOCK;
        for (uint64_t k = next() % 3 + 1; k > 0; k--) {
            uint32_t y = start + next() % size;
            add_edge(&edge, x, y);
            if (insert(&path, (uint64_t)x << 32 | y)) {
                push(&delta, (uint64_t)x << 32 | y);
                checksum += (uint64_t)x * y;
            }
        }
    }

    unsigned rounds = 0;
    while (delta.length > 0) {
        rounds++;
        Pairs fresh = {0};
        for (size_t i = 0; i < delta.length; i++) {
            uint64_t x = delta.pairs[i] >> 32;
            Entry *e = entry(&edge, delta.pairs[i] & UINT32_MAX);
            for (size_t j = 0; j < e->length; j++) {
                uint64_t z = e->successors[j];
                if (insert(&path, x << 32 | z)) {
                    push(&fresh, x << 32 | z);
                    checksum += x * z;
                }
            }
        }
        free(delta.pairs);
        delta = fresh;
    }
    printf("%zu %u %llu\n", path.count, rounds, (unsigned long long)checksum);

    free(delta.pairs);
    free(path.slots);
    for (size_t i = 0; i < edge.capacity; i++) free(edge.slots[i].successors);
    free(edge.slots);
}
