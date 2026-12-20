// Word frequency: count the words of a text, and print the twenty most frequent.
#include <ctype.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    char *word; // NULL in an empty slot
    int count;
} Entry;

// C has no hash map, so the counts are kept in a table of the program's own:
// open addressing with linear probing, by FNV-1a, doubled when half full.
static Entry *table;
static size_t capacity, size;

static uint64_t hash(const char *word) {
    uint64_t h = 14695981039346656037u;
    for (; *word; word++) h = (h ^ (unsigned char)*word) * 1099511628211u;
    return h;
}

// The slot that holds `word`, or the empty one where it would go.
static Entry *slot(const char *word) {
    size_t i = hash(word) & (capacity - 1);
    while (table[i].word && strcmp(table[i].word, word)) i = (i + 1) & (capacity - 1);
    return &table[i];
}

static void grow(void) {
    Entry *old = table;
    size_t old_capacity = capacity;
    capacity = capacity ? 2 * capacity : 64;
    table = calloc(capacity, sizeof *table);
    for (size_t i = 0; i < old_capacity; i++)
        if (old[i].word) *slot(old[i].word) = old[i];
    free(old);
}

static void count(const char *word) {
    if (2 * (size + 1) > capacity) grow();
    Entry *entry = slot(word);
    if (!entry->word) {
        entry->word = strdup(word);
        size++;
    }
    entry->count++;
}

// The most frequent first, and words as frequent in order.
static int compare(const void *left, const void *right) {
    const Entry *a = left, *b = right;
    if (a->count != b->count) return b->count - a->count;
    return strcmp(a->word, b->word);
}

int main(void) {
    size_t word_capacity = 64, length = 0;
    char *word = malloc(word_capacity);
    int c;
    do {
        c = getchar();
        // A word is a run of letters, and any character past ASCII is one.
        if (c != EOF && (isalpha(c) || c >= 128)) {
            if (length + 1 == word_capacity) word = realloc(word, word_capacity *= 2);
            word[length++] = tolower(c);
        } else if (length > 0) {
            word[length] = '\0';
            count(word);
            length = 0;
        }
    } while (c != EOF);

    Entry *entries = malloc(size * sizeof *entries);
    for (size_t i = 0, j = 0; i < capacity; i++)
        if (table[i].word) entries[j++] = table[i];
    qsort(entries, size, sizeof *entries, compare);
    printf("%zu words\n", size);
    for (size_t i = 0; i < size && i < 20; i++) printf("%d\t%s\n", entries[i].count, entries[i].word);

    for (size_t i = 0; i < size; i++) free(entries[i].word);
    free(entries);
    free(table);
    free(word);
}
