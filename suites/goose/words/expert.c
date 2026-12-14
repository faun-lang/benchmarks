// Words: make a text of N words, and count how often each occurs in a
// hand-written open-addressed table whose keys are views into the text.
// A C translation of Goose's bench/cpp/words.cpp (Apache-2.0), its open
// addressing row, changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    const char *at;
    size_t length;
} Word;

typedef struct {
    Word key;
    int32_t count;
} Slot;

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

static uint64_t fnv(Word word) {
    uint64_t h = 0xcbf29ce484222325u;
    for (size_t i = 0; i < word.length; i++) h = (h ^ (unsigned char)word.at[i]) * 0x100000001b3u;
    return h;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: words WORDS\n");
        return 2;
    }
    uint64_t n = strtoull(argv[1], NULL, 10), vocab = n / 10 + 16;
    size_t length;
    char *text = made_text(n, vocab, &length);

    size_t room = 16, found = 0;
    Word *words = malloc(room * sizeof *words);
    for (size_t i = 0; i < length; i++) {
        size_t start = i;
        while (text[i] != ' ') i++;
        if (found == room) words = realloc(words, (room *= 2) * sizeof *words);
        words[found++] = (Word){text + start, i - start};
    }

    size_t slot_count = 16;
    while (slot_count < vocab * 4) slot_count *= 2;
    Slot *slots = calloc(slot_count, sizeof *slots);
    long long distinct = 0, total = 0;
    for (size_t i = 0; i < found; i++) {
        Word word = words[i];
        for (size_t at = fnv(word) & (slot_count - 1);; at = (at + 1) & (slot_count - 1)) {
            Slot *slot = &slots[at];
            if (slot->count == 0) {
                *slot = (Slot){word, 1};
                distinct++;
                break;
            }
            if (slot->key.length == word.length && memcmp(slot->key.at, word.at, word.length) == 0) {
                slot->count++;
                break;
            }
        }
    }
    for (size_t at = 0; at < slot_count; at++)
        if (slots[at].count > 0)
            total += slots[at].count * (long long)(slots[at].key.length + (unsigned char)slots[at].key.at[0]);
    printf("%zu\n%lld\n%lld\n", found, distinct, total);
    free(slots);
    free(words);
    free(text);
    return 0;
}
