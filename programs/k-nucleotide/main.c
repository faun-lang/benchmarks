// K-nucleotide: count every run of k bases of a DNA sequence in a hash map.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// A run of bases is a key of two bits a base. A count of 0 marks an empty entry.
typedef struct {
    uint64_t key;
    uint32_t count;
} Entry;

typedef struct {
    Entry *entries;
    size_t capacity, size;
} Map;

// Open addressing with linear probing: the entry for key, or the empty one where it goes.
static Entry *find(Entry *entries, size_t capacity, uint64_t key) {
    size_t i = (key ^ key >> 7) & (capacity - 1);
    while (entries[i].count && entries[i].key != key) i = (i + 1) & (capacity - 1);
    return &entries[i];
}

static void add(Map *map, uint64_t key) {
    if (2 * (map->size + 1) > map->capacity) {
        size_t capacity = 2 * map->capacity;
        Entry *entries = calloc(capacity, sizeof *entries);
        for (size_t i = 0; i < map->capacity; i++)
            if (map->entries[i].count) *find(entries, capacity, map->entries[i].key) = map->entries[i];
        free(map->entries);
        map->entries = entries;
        map->capacity = capacity;
    }
    Entry *entry = find(map->entries, map->capacity, key);
    if (!entry->count) {
        entry->key = key;
        map->size++;
    }
    entry->count++;
}

static int code(char base) {
    switch (base) {
    case 'A': case 'a': return 0;
    case 'C': case 'c': return 1;
    case 'G': case 'g': return 2;
    default: return 3;
    }
}

static Map count(const char *sequence, size_t length, int k) {
    Map map = {calloc(64, sizeof(Entry)), 64, 0};
    uint64_t key = 0, mask = ((uint64_t)1 << 2 * k) - 1;
    for (size_t i = 0; i < length; i++) {
        key = (key << 2 | sequence[i]) & mask;
        if (i + 1 >= k) add(&map, key);
    }
    return map;
}

// The most frequent first, and those as frequent in order of their bases.
static int by_count(const void *a, const void *b) {
    const Entry *x = a, *y = b;
    if (x->count != y->count) return x->count < y->count ? 1 : -1;
    return x->key < y->key ? -1 : 1;
}

static void print_frequencies(const char *sequence, size_t length, int k) {
    Map map = count(sequence, length, k);
    size_t size = 0;
    for (size_t i = 0; i < map.capacity; i++)
        if (map.entries[i].count) map.entries[size++] = map.entries[i];
    qsort(map.entries, size, sizeof *map.entries, by_count);
    for (size_t i = 0; i < size; i++) {
        char run[k + 1];
        for (int j = 0; j < k; j++) run[j] = "ACGT"[map.entries[i].key >> 2 * (k - 1 - j) & 3];
        run[k] = '\0';
        printf("%s %.3f\n", run, 100.0 * map.entries[i].count / (length - k + 1));
    }
    putchar('\n');
    free(map.entries);
}

static void print_count(const char *sequence, size_t length, const char *run) {
    int k = strlen(run);
    Map map = count(sequence, length, k);
    uint64_t key = 0;
    for (int i = 0; i < k; i++) key = key << 2 | code(run[i]);
    printf("%u\t%s\n", find(map.entries, map.capacity, key)->count, run);
    free(map.entries);
}

int main(void) {
    char line[256];
    while (fgets(line, sizeof line, stdin) && strncmp(line, ">THREE", 6) != 0) {}

    size_t length = 0, capacity = 1 << 20;
    char *sequence = malloc(capacity);
    while (fgets(line, sizeof line, stdin) && line[0] != '>') {
        for (char *c = line; *c && *c != '\n'; c++) {
            if (length == capacity) sequence = realloc(sequence, capacity *= 2);
            sequence[length++] = code(*c);
        }
    }

    print_frequencies(sequence, length, 1);
    print_frequencies(sequence, length, 2);
    const char *runs[] = {"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"};
    for (int i = 0; i < 5; i++) print_count(sequence, length, runs[i]);
    free(sequence);
}
