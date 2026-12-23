// Savings: add interest to every account in a hash map, month after month.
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
// linear probing, doubled when half full. No account is ever empty, so an
// empty slot is one with no balance.
typedef struct {
    uint64_t number, balance;
} Account;

typedef struct {
    Account *slots;
    size_t capacity, count;
} Map;

// The slot that holds the account, or else the empty slot where it would go.
static Account *find(const Map *map, uint64_t number) {
    size_t mask = map->capacity - 1;
    size_t i = mix(number) & mask;
    while (map->slots[i].balance && map->slots[i].number != number) i = (i + 1) & mask;
    return &map->slots[i];
}

static void insert(Map *map, uint64_t number, uint64_t balance) {
    if (2 * (map->count + 1) > map->capacity) {
        Map old = *map;
        map->capacity = old.capacity ? 2 * old.capacity : 16;
        map->slots = calloc(map->capacity, sizeof *map->slots);
        for (size_t i = 0; i < old.capacity; i++) {
            if (old.slots[i].balance) *find(map, old.slots[i].number) = old.slots[i];
        }
        free(old.slots);
    }
    Account *account = find(map, number);
    if (!account->balance) map->count++;
    *account = (Account){number, balance};
}

int main(int argc, char **argv) {
    uint64_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    Map accounts = {0};
    for (uint64_t i = 0; i < n; i++) insert(&accounts, mix(i), 100 * (i % 1000 + 1));

    uint64_t deposits = n / 100;
    for (uint64_t month = 0; month < 120; month++) {
        for (uint64_t k = 0; k < deposits; k++) {
            uint64_t r = mix(n + month * deposits + k);
            find(&accounts, mix(r % n))->balance += (r >> 32) % 10000 + 1;
        }
        for (size_t i = 0; i < accounts.capacity; i++) {
            Account *account = &accounts.slots[i];
            if (account->balance) account->balance += account->balance / 1000;
        }
    }

    uint64_t total = 0, checksum = 0;
    for (size_t i = 0; i < accounts.capacity; i++) {
        total += accounts.slots[i].balance;
        checksum += accounts.slots[i].number * accounts.slots[i].balance;
    }
    printf("accounts %zu\ntotal %" PRIu64 "\nchecksum %" PRIu64 "\n", accounts.count, total, checksum);
    free(accounts.slots);
}
