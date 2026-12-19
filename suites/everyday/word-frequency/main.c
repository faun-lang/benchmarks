// Word frequency: count the words of a text, and print the most frequent.
#include <ctype.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    char *word; // NULL in an empty slot
    uint32_t count;
} Entry;

// C has no hash map, so the counts are kept in one of the program's own: open
// addressing with linear probing, by FNV-1a, doubled when half full.
typedef struct {
    Entry *slots;
    size_t capacity, size;
} Counts;

static uint64_t hash(const char *word) {
    uint64_t h = 14695981039346656037u;
    for (; *word; word++) h = (h ^ (unsigned char)*word) * 1099511628211u;
    return h;
}

// The slot that holds `word`, or the empty one where it would go.
static Entry *slot(Entry *slots, size_t capacity, const char *word) {
    size_t at = hash(word) & (capacity - 1);
    while (slots[at].word && strcmp(slots[at].word, word)) at = (at + 1) & (capacity - 1);
    return &slots[at];
}

static void grow(Counts *counts) {
    size_t capacity = counts->capacity ? counts->capacity * 2 : 64;
    Entry *slots = calloc(capacity, sizeof *slots);
    for (size_t i = 0; i < counts->capacity; i++)
        if (counts->slots[i].word) *slot(slots, capacity, counts->slots[i].word) = counts->slots[i];
    free(counts->slots);
    counts->slots = slots;
    counts->capacity = capacity;
}

static void count(Counts *counts, const char *word) {
    if (2 * (counts->size + 1) > counts->capacity) grow(counts);
    Entry *entry = slot(counts->slots, counts->capacity, word);
    if (!entry->word) {
        entry->word = strdup(word);
        counts->size++;
    }
    entry->count++;
}

// The most frequent first, and words as frequent in order.
static int compare(const void *left, const void *right) {
    const Entry *a = left, *b = right;
    if (a->count != b->count) return a->count < b->count ? 1 : -1;
    return strcmp(a->word, b->word);
}

int main(void) {
    Counts counts = {0};
    size_t capacity = 64, length = 0;
    char *word = malloc(capacity);
    int c;
    do {
        c = getchar();
        if (c != EOF && (isalpha(c) || c >= 128)) {
            if (length + 1 == capacity) word = realloc(word, capacity *= 2);
            word[length++] = tolower(c);
        } else if (length > 0) {
            word[length] = '\0';
            count(&counts, word);
            length = 0;
        }
    } while (c != EOF);
    free(word);

    // The entries, moved to the front of the slots, in order.
    size_t size = counts.size, filled = 0;
    Entry *entries = counts.slots;
    for (size_t i = 0; i < counts.capacity; i++)
        if (entries[i].word) entries[filled++] = entries[i];
    qsort(entries, size, sizeof *entries, compare);

    printf("%zu words\n", size);
    for (size_t i = 0; i < size && i < 20; i++)
        printf("%u\t%s\n", entries[i].count, entries[i].word);

    for (size_t i = 0; i < size; i++) free(entries[i].word);
    free(entries);
    return 0;
}
