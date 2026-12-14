// Word frequency: count the words of a text, and print the most frequent.
#include <ctype.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <khash.h>

KHASH_MAP_INIT_STR(counts, uint32_t)

typedef struct {
    const char *word;
    uint32_t count;
} Entry;

// The most frequent first, and words as frequent in order.
static int compare(const void *left, const void *right) {
    const Entry *a = left, *b = right;
    if (a->count != b->count) return a->count < b->count ? 1 : -1;
    return strcmp(a->word, b->word);
}

static void count(khash_t(counts) *counts, const char *word) {
    int absent;
    khiter_t at = kh_put(counts, counts, word, &absent);
    if (absent) {
        kh_key(counts, at) = strdup(word);
        kh_value(counts, at) = 0;
    }
    kh_value(counts, at)++;
}

int main(void) {
    khash_t(counts) *counts = kh_init(counts);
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
            count(counts, word);
            length = 0;
        }
    } while (c != EOF);
    free(word);

    size_t size = kh_size(counts), filled = 0;
    Entry *entries = malloc(size * sizeof *entries);
    const char *key;
    uint32_t value;
    kh_foreach(counts, key, value, entries[filled++] = ((Entry){key, value}));
    qsort(entries, size, sizeof *entries, compare);

    printf("%zu words\n", size);
    for (size_t i = 0; i < size && i < 20; i++)
        printf("%u\t%s\n", entries[i].count, entries[i].word);

    for (size_t i = 0; i < size; i++) free((char *)entries[i].word);
    free(entries);
    kh_destroy(counts, counts);
    return 0;
}
