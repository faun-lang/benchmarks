// Baskets: add up each small order by product in a hash map of its own, and price it.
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
// linear probing, doubled when more than half full. A line is for one item at
// least, so an empty slot is one with no quantity.
typedef struct {
    uint64_t product, quantity;
} Item;

typedef struct {
    Item *slots;
    size_t capacity, count;
} Map;

// The slot that holds the product, or else the empty slot where it would go.
static Item *find(const Map *map, uint64_t product) {
    size_t mask = map->capacity - 1;
    size_t i = mix(product) & mask;
    while (map->slots[i].quantity && map->slots[i].product != product) i = (i + 1) & mask;
    return &map->slots[i];
}

static void add(Map *map, uint64_t product, uint64_t quantity) {
    if (2 * (map->count + 1) > map->capacity) {
        Map old = *map;
        map->capacity = old.capacity ? 2 * old.capacity : 8;
        map->slots = calloc(map->capacity, sizeof *map->slots);
        for (size_t i = 0; i < old.capacity; i++) {
            if (old.slots[i].quantity) *find(map, old.slots[i].product) = old.slots[i];
        }
        free(old.slots);
    }
    Item *item = find(map, product);
    if (!item->quantity) map->count++;
    item->product = product;
    item->quantity += quantity;
}

int main(int argc, char **argv) {
    uint64_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    uint64_t products = 0, free_items = 0, total = 0;
    for (uint64_t order = 0; order < n; order++) {
        Map basket = {0};
        uint64_t lines = mix(9 * order) % 8 + 1;
        for (uint64_t line = 1; line <= lines; line++) {
            uint64_t r = mix(9 * order + line);
            add(&basket, r % 30, (r >> 32) % 3 + 1);
        }
        products += basket.count;
        for (size_t i = 0; i < basket.capacity; i++) {
            Item item = basket.slots[i];
            if (!item.quantity) continue;
            free_items += item.quantity / 3;
            total += (item.quantity - item.quantity / 3) * (99 + 50 * item.product);
        }
        free(basket.slots);
    }
    printf("products %" PRIu64 "\nfree %" PRIu64 "\ntotal %" PRIu64 "\n", products, free_items, total);
}
