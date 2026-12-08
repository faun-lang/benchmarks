// Words: make a text of N words, and count how often each occurs in a hash
// map that owns a copy of each word it holds.
// A C translation of Goose's bench/cpp/words.cpp (Apache-2.0), its
// unordered_map<string> row, changed to take its size as an argument.
// C has no hash map, so this uses klib's khash.h.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <khash.h>

KHASH_MAP_INIT_STR(counts, int32_t)

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

// A text of `n` words and a space after each, drawn from a made-up
// vocabulary with the words at its front the likeliest.
static char *made_text(uint64_t n, uint64_t vocab, size_t *length) {
    uint64_t r = 12345;
    char (*dict)[16] = malloc(vocab * sizeof *dict);
    for (uint64_t i = 0; i < vocab; i++) {
        r = xs_next(r);
        size_t len = 3 + r % 12;
        for (size_t j = 0; j < len; j++) {
            r = xs_next(r);
            dict[i][j] = 'a' + r % 26;
        }
        dict[i][len] = '\0';
    }
    size_t room = 64, used = 0;
    char *text = malloc(room);
    for (uint64_t i = 0; i < n; i++) {
        r = xs_next(r);
        uint64_t a = r % vocab;
        const char *word = dict[a * a / vocab];
        size_t len = strlen(word);
        if (used + len + 1 > room) text = realloc(text, room = room * 2 + len);
        memcpy(text + used, word, len);
        used += len;
        text[used++] = ' ';
    }
    free(dict);
    *length = used;
    return text;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: words WORDS\n");
        return 2;
    }
    uint64_t n = strtoull(argv[1], NULL, 10);
    size_t length;
    char *text = made_text(n, n / 10 + 16, &length);

    // The words, each ended in place where its space was.
    size_t room = 16, found = 0;
    char **words = malloc(room * sizeof *words);
    for (size_t i = 0; i < length; i++) {
        if (found == room) words = realloc(words, (room *= 2) * sizeof *words);
        words[found++] = text + i;
        while (text[i] != ' ') i++;
        text[i] = '\0';
    }

    khash_t(counts) *counts = kh_init(counts);
    for (size_t i = 0; i < found; i++) {
        int absent;
        khiter_t at = kh_put(counts, counts, words[i], &absent);
        if (absent) {
            kh_key(counts, at) = strdup(words[i]);
            kh_value(counts, at) = 0;
        }
        kh_value(counts, at)++;
    }
    long long total = 0;
    const char *key;
    int32_t count;
    kh_foreach(counts, key, count, total += count * (long long)(strlen(key) + (unsigned char)key[0]));
    printf("%zu\n%u\n%lld\n", found, kh_size(counts), total);

    kh_foreach(counts, key, count, free((char *)key));
    kh_destroy(counts, counts);
    free(words);
    free(text);
    return 0;
}
