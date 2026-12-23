// Dead links: follow every address of a site through its redirects, to a page or to nothing.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    char *address; // NULL in an empty slot
    char *target;
} Link;

// C has no hash map, so the links are kept in a table of the program's own:
// open addressing with linear probing, by FNV-1a, doubled when half full.
typedef struct {
    Link *slots;
    size_t capacity, count;
} Map;

static uint64_t hash(const char *key) {
    uint64_t h = 14695981039346656037u;
    for (; *key; key++) h = (h ^ (unsigned char)*key) * 1099511628211u;
    return h;
}

// The slot that holds the address, or else the empty slot where it would go.
static Link *find(const Map *map, const char *address) {
    size_t mask = map->capacity - 1;
    size_t i = hash(address) & mask;
    while (map->slots[i].address && strcmp(map->slots[i].address, address)) i = (i + 1) & mask;
    return &map->slots[i];
}

static void insert(Map *map, const char *address, const char *target) {
    if (2 * (map->count + 1) > map->capacity) {
        Map old = *map;
        map->capacity = old.capacity ? 2 * old.capacity : 64;
        map->slots = calloc(map->capacity, sizeof *map->slots);
        for (size_t i = 0; i < old.capacity; i++) {
            if (old.slots[i].address) *find(map, old.slots[i].address) = old.slots[i];
        }
        free(old.slots);
    }
    Link *link = find(map, address);
    if (link->address) {
        free(link->target);
    } else {
        link->address = strdup(address);
        map->count++;
    }
    link->target = strdup(target);
}

int main(void) {
    Map site = {0};
    char *line = NULL;
    size_t length = 0;
    while (getline(&line, &length, stdin) != -1) {
        char *target = line;
        char *address = strsep(&target, " ");
        if (!target) continue;
        target[strcspn(target, "\n")] = '\0';
        insert(&site, address, target);
    }
    free(line);

    size_t pages = 0, dead = 0, redirects = 0, longest = 0;
    for (size_t i = 0; i < site.capacity; i++) {
        if (!site.slots[i].address) continue;
        const char *target = site.slots[i].target;
        size_t followed = 0;
        while (target && strcmp(target, "-")) {
            followed++;
            target = find(&site, target)->target;
        }
        if (target) {
            pages++;
        } else {
            dead++;
        }
        redirects += followed;
        if (followed > longest) longest = followed;
    }
    printf("addresses %zu\npages reached %zu\ndead %zu\n", site.count, pages, dead);
    printf("redirects followed %zu\nlongest %zu\n", redirects, longest);

    for (size_t i = 0; i < site.capacity; i++) {
        free(site.slots[i].address);
        free(site.slots[i].target);
    }
    free(site.slots);
}
