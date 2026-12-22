// Group by: one function that groups anything, used on purchases twice.
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// The items that share a key. C has no hash map, so the groups are kept in a
// table of the program's own: open addressing with linear probing, doubled
// when half full. Keys are hashed and compared as bytes.
typedef struct {
    void *key; // NULL in an empty slot
    const void **items;
    size_t length, capacity;
} Group;

typedef struct {
    Group *slots;
    size_t capacity, count, key_size;
} Groups;

static uint64_t hash(const unsigned char *key, size_t size) {
    uint64_t h = 14695981039346656037u;
    for (size_t i = 0; i < size; i++) h = (h ^ key[i]) * 1099511628211u;
    return h;
}

static Group *slot(Group *slots, size_t capacity, const void *key, size_t size) {
    size_t at = hash(key, size) & (capacity - 1);
    while (slots[at].key && memcmp(slots[at].key, key, size)) at = (at + 1) & (capacity - 1);
    return &slots[at];
}

static void grow(Groups *groups) {
    size_t capacity = groups->capacity ? groups->capacity * 2 : 64;
    Group *slots = calloc(capacity, sizeof *slots);
    for (size_t i = 0; i < groups->capacity; i++) {
        Group *group = &groups->slots[i];
        if (group->key) *slot(slots, capacity, group->key, groups->key_size) = *group;
    }
    free(groups->slots);
    groups->slots = slots;
    groups->capacity = capacity;
}

// Group `count` items of `size` bytes each by the key of `key_size` bytes
// that `key` writes for each, as `qsort` takes any array.
static Groups group_by(const void *items, size_t count, size_t size, size_t key_size,
                       void (*key)(const void *item, void *key)) {
    Groups groups = {.key_size = key_size};
    unsigned char bytes[key_size];
    for (const char *item = items; item < (const char *)items + count * size; item += size) {
        key(item, bytes);
        if (2 * (groups.count + 1) > groups.capacity) grow(&groups);
        Group *group = slot(groups.slots, groups.capacity, bytes, key_size);
        if (!group->key) {
            group->key = memcpy(malloc(key_size), bytes, key_size);
            groups.count++;
        }
        if (group->length == group->capacity) {
            group->capacity = group->capacity ? group->capacity * 2 : 4;
            group->items = realloc(group->items, group->capacity * sizeof *group->items);
        }
        group->items[group->length++] = item;
    }
    return groups;
}

static void free_groups(Groups *groups) {
    for (size_t i = 0; i < groups->capacity; i++) {
        free(groups->slots[i].key);
        free(groups->slots[i].items);
    }
    free(groups->slots);
}

typedef struct {
    char customer[16], item[16];
    uint64_t cents;
} Purchase;

static void customer(const void *purchase, void *key) {
    strncpy(key, ((const Purchase *)purchase)->customer, 16);
}

static void item_length(const void *purchase, void *key) {
    size_t length = strlen(((const Purchase *)purchase)->item);
    memcpy(key, &length, sizeof length);
}

typedef struct {
    const char *customer;
    uint64_t cents;
} Spender;

// Most spent first, and by name where as much.
static int by_spending(const void *left, const void *right) {
    const Spender *a = left, *b = right;
    if (a->cents != b->cents) return a->cents < b->cents ? 1 : -1;
    return strcmp(a->customer, b->customer);
}

typedef struct {
    size_t length, count;
} Length;

static int by_length(const void *left, const void *right) {
    const Length *a = left, *b = right;
    return (a->length > b->length) - (a->length < b->length);
}

int main(void) {
    size_t count = 0, capacity = 1024;
    Purchase *purchases = malloc(capacity * sizeof *purchases), *next = purchases;
    char *line = NULL;
    size_t length = 0;
    while (getline(&line, &length, stdin) != -1) {
        char *rest = line;
        *next = (Purchase){0};
        strncpy(next->customer, strsep(&rest, " "), sizeof next->customer - 1);
        strncpy(next->item, strsep(&rest, " "), sizeof next->item - 1);
        next->cents = strtoull(rest, NULL, 10);
        if (++count == capacity) purchases = realloc(purchases, (capacity *= 2) * sizeof *purchases);
        next = &purchases[count];
    }
    free(line);

    Groups by_customer = group_by(purchases, count, sizeof *purchases, 16, customer);
    Spender *spenders = malloc(by_customer.count * sizeof *spenders);
    size_t filled = 0;
    for (size_t i = 0; i < by_customer.capacity; i++) {
        Group *group = &by_customer.slots[i];
        if (!group->key) continue;
        Spender spender = {group->key, 0};
        for (size_t j = 0; j < group->length; j++) spender.cents += ((const Purchase *)group->items[j])->cents;
        spenders[filled++] = spender;
    }
    qsort(spenders, filled, sizeof *spenders, by_spending);
    for (size_t i = 0; i < filled && i < 3; i++) printf("%s spent %" PRIu64 "\n", spenders[i].customer, spenders[i].cents);

    Groups by_item_length = group_by(purchases, count, sizeof *purchases, sizeof(size_t), item_length);
    Length *lengths = malloc(by_item_length.count * sizeof *lengths);
    filled = 0;
    for (size_t i = 0; i < by_item_length.capacity; i++) {
        Group *group = &by_item_length.slots[i];
        if (group->key) lengths[filled++] = (Length){*(size_t *)group->key, group->length};
    }
    qsort(lengths, filled, sizeof *lengths, by_length);
    for (size_t i = 0; i < filled; i++) printf("%zu items of %zu letters\n", lengths[i].count, lengths[i].length);

    free(spenders);
    free(lengths);
    free_groups(&by_customer);
    free_groups(&by_item_length);
    free(purchases);
}
