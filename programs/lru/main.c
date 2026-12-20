// LRU: a cache of fixed capacity that evicts the least recently used entry.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define CAPACITY 32768
#define KEYS 65536
// Twice the capacity, so the table is at most half full.
#define TABLE (2 * CAPACITY)

// The entries are linked by their numbers in a list from the most recently
// used to the least, around entry 0, which holds no key.
typedef struct {
    uint32_t key, value, previous, next;
} Entry;

static Entry entries[CAPACITY + 1];
static uint32_t used;

// C has no hash map, so the cache has one of its own, open addressing with
// linear probing, each slot the number of an entry, or 0 when empty.
static uint32_t table[TABLE];

static uint64_t seed;

static uint32_t random_key(void) {
    seed = seed * 6364136223846793005u + 1442695040888963407u;
    return (seed >> 32) % KEYS;
}

static size_t home(uint32_t key) {
    uint64_t z = key;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return (z ^ z >> 31) & (TABLE - 1);
}

// The slot that holds `key`, or else the empty slot where it would go.
static size_t probe(uint32_t key) {
    size_t i = home(key);
    while (table[i] && entries[table[i]].key != key) i = (i + 1) & (TABLE - 1);
    return i;
}

// Empties slot `i`, moving back each entry after it that would otherwise be
// passed over, so that no probe stops short.
static void forget(size_t i) {
    for (size_t j = (i + 1) & (TABLE - 1); table[j]; j = (j + 1) & (TABLE - 1)) {
        if (((j - home(entries[table[j]].key)) & (TABLE - 1)) >= ((j - i) & (TABLE - 1))) {
            table[i] = table[j];
            i = j;
        }
    }
    table[i] = 0;
}

static void unlink(uint32_t e) {
    entries[entries[e].previous].next = entries[e].next;
    entries[entries[e].next].previous = entries[e].previous;
}

static void push_front(uint32_t e) {
    entries[e].previous = 0;
    entries[e].next = entries[0].next;
    entries[entries[0].next].previous = e;
    entries[0].next = e;
}

static int get(uint32_t key, uint32_t *value) {
    uint32_t e = table[probe(key)];
    if (!e) return 0;
    unlink(e);
    push_front(e);
    *value = entries[e].value;
    return 1;
}

static void put(uint32_t key, uint32_t value) {
    size_t i = probe(key);
    uint32_t e = table[i];
    if (e) {
        unlink(e);
    } else if (used < CAPACITY) {
        e = table[i] = ++used;
    } else {
        e = entries[0].previous;
        unlink(e);
        forget(probe(entries[e].key));
        table[probe(key)] = e;
    }
    entries[e].key = key;
    entries[e].value = value;
    push_front(e);
}

int main(int argc, char **argv) {
    uint32_t steps = argc > 1 ? strtoul(argv[1], NULL, 10) : 100000;
    uint64_t hits = 0, misses = 0, sum = 0;
    for (uint32_t step = 0; step < steps; step++) {
        uint32_t value;
        if (get(random_key(), &value)) {
            hits++;
            sum += value;
        } else {
            misses++;
        }
        put(random_key(), step);
    }
    printf("%llu %llu %llu\n", (unsigned long long)hits, (unsigned long long)misses, (unsigned long long)sum);
}
