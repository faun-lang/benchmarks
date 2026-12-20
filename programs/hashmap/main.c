// Hashmap: put, delete and look up keys in a hash table of its own, open addressing with linear probing.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    uint64_t key, value;
    enum { EMPTY, FULL, DELETED } state;
} Slot;

typedef struct {
    Slot *slots;
    size_t capacity, used;
} Table;

// SplitMix64's finalizer.
static uint64_t mix(uint64_t key) {
    key = (key ^ key >> 30) * 0xbf58476d1ce4e5b9;
    key = (key ^ key >> 27) * 0x94d049bb133111eb;
    return key ^ key >> 31;
}

// The slot that holds `key`, or else the empty slot where it would go.
static Slot *probe(const Table *t, uint64_t key) {
    size_t mask = t->capacity - 1;
    for (size_t i = mix(key) & mask;; i = (i + 1) & mask) {
        Slot *slot = &t->slots[i];
        if (slot->state == EMPTY || (slot->state == FULL && slot->key == key)) return slot;
    }
}

static void put(Table *t, uint64_t key, uint64_t value);

static void grow(Table *t) {
    Table old = *t;
    t->capacity *= 2;
    t->slots = calloc(t->capacity, sizeof(Slot));
    t->used = 0;
    for (size_t i = 0; i < old.capacity; i++) {
        if (old.slots[i].state == FULL) put(t, old.slots[i].key, old.slots[i].value);
    }
    free(old.slots);
}

static void put(Table *t, uint64_t key, uint64_t value) {
    if (t->used * 10 >= t->capacity * 7) grow(t);
    Slot *slot = probe(t, key);
    if (slot->state == EMPTY) t->used++;
    *slot = (Slot){key, value, FULL};
}

static void delete(Table *t, uint64_t key) {
    Slot *slot = probe(t, key);
    if (slot->state == FULL) slot->state = DELETED;
}

int main(int argc, char **argv) {
    uint64_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    Table t = {calloc(16, sizeof(Slot)), 16, 0};
    for (uint64_t key = 0; key < n; key++) put(&t, key, 2 * key);
    for (uint64_t key = 0; key < n; key += 2) delete(&t, key);
    for (uint64_t key = n; key < n + n / 2; key++) put(&t, key, 2 * key);

    uint64_t found = 0, sum = 0;
    for (uint64_t key = 0; key < n + n / 2; key++) {
        Slot *slot = probe(&t, key);
        if (slot->state == FULL) {
            found++;
            sum += slot->value;
        }
    }
    printf("%llu %llu\n", (unsigned long long)found, (unsigned long long)sum);
    free(t.slots);
}
