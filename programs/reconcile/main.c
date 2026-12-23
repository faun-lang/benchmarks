// Reconcile: settle invoices in a hash map against payments, and add up what is still owed.
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>

static uint64_t mix(uint64_t i) {
    uint64_t z = i + 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

// C has no hash map, so the program has one of its own, open addressing with
// linear probing, doubled when half full. An invoice in it always owes
// something, so an empty slot is one that owes nothing.
typedef struct {
    uint64_t number, owed;
} Invoice;

typedef struct {
    Invoice *slots;
    size_t capacity, count;
} Map;

// The slot that holds the invoice, or else the empty slot where it would go.
static Invoice *find(const Map *map, uint64_t number) {
    size_t mask = map->capacity - 1;
    size_t i = mix(number) & mask;
    while (map->slots[i].owed && map->slots[i].number != number) i = (i + 1) & mask;
    return &map->slots[i];
}

static void insert(Map *map, uint64_t number, uint64_t owed) {
    if (2 * (map->count + 1) > map->capacity) {
        Map old = *map;
        map->capacity = old.capacity ? 2 * old.capacity : 16;
        map->slots = calloc(map->capacity, sizeof *map->slots);
        for (size_t i = 0; i < old.capacity; i++) {
            if (old.slots[i].owed) *find(map, old.slots[i].number) = old.slots[i];
        }
        free(old.slots);
    }
    Invoice *slot = find(map, number);
    if (!slot->owed) map->count++;
    *slot = (Invoice){number, owed};
}

// Empties a slot, moving back each invoice after it that would otherwise be
// passed over, so that no probe stops short.
static void delete(Map *map, Invoice *slot) {
    size_t mask = map->capacity - 1;
    size_t i = slot - map->slots;
    for (size_t j = (i + 1) & mask; map->slots[j].owed; j = (j + 1) & mask) {
        size_t home = mix(map->slots[j].number) & mask;
        if (((j - home) & mask) >= ((j - i) & mask)) {
            map->slots[i] = map->slots[j];
            i = j;
        }
    }
    map->slots[i] = (Invoice){0};
    map->count--;
}

int main(int argc, char **argv) {
    uint64_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    Map unpaid = {0};
    uint64_t sent = 0;
    for (; sent < n; sent++) insert(&unpaid, mix(sent), sent % 1000 + 1);

    uint64_t settled = 0, mistaken = 0;
    for (uint64_t j = 0; j < 4 * n; j++) {
        if (j % 2 == 0) {
            insert(&unpaid, mix(sent), sent % 1000 + 1);
            sent++;
        }
        uint64_t r = mix(4 * n + j);
        uint64_t paid = (r >> 32) % 1000 + 1;
        Invoice *invoice = find(&unpaid, mix(r % sent));
        if (!invoice->owed) {
            mistaken++;
        } else if (invoice->owed > paid) {
            invoice->owed -= paid;
        } else {
            delete(&unpaid, invoice);
            settled++;
        }
    }

    uint64_t owing = 0, checksum = 0;
    for (size_t i = 0; i < unpaid.capacity; i++) {
        owing += unpaid.slots[i].owed;
        checksum += unpaid.slots[i].number * unpaid.slots[i].owed;
    }
    printf("settled %" PRIu64 "\nmistaken %" PRIu64 "\n", settled, mistaken);
    printf("unpaid %zu\nowing %" PRIu64 " %" PRIu64 "\n", unpaid.count, owing, checksum);
    free(unpaid.slots);
}
