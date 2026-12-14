// Words: make a text of N words, and count how often each occurs in a
// hand-written open-addressed table whose keys are views into the text.
// Goose's bench/cpp/words.cpp, VARIANT 2, in C (Apache-2.0): see the suite's README for what differs.
// Word frequency counting: see bench/goose/words.goose.
//   a hand-rolled open-addressed table over string_view keys, the direct
//   analogue of the Goose version.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static inline uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static inline uint64_t xs_mod(uint64_t x, uint64_t k) { return x % k; }

static inline void emit(long long v) { printf("%lld\n", v); }

// std::string: a growing buffer of chars.
typedef struct {
    char *data;
    size_t size, cap;
} String;

static void string_push(String *s, char c) {
    if (s->size == s->cap) {
        s->cap = s->cap ? s->cap * 2 : 1;
        s->data = realloc(s->data, s->cap);
    }
    s->data[s->size++] = c;
}

static void string_append(String *s, const char *data, size_t size) {
    if (s->size + size > s->cap) {
        while (s->size + size > s->cap) s->cap = s->cap ? s->cap * 2 : 1;
        s->data = realloc(s->data, s->cap);
    }
    memcpy(s->data + s->size, data, size);
    s->size += size;
}

// std::string_view: a part of another string.
typedef struct {
    const char *data;
    size_t size;
} StringView;

static long long fnv(StringView s) {
    uint64_t h = 0xcbf29ce484222325ull;
    for (size_t i = 0; i < s.size; i++) h = (h ^ (unsigned char)s.data[i]) * 0x100000001b3ull;
    return (long long)h;
}

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: words SIZE\n");
        return 2;
    }
    const long long vocab = n / 10 + 16;
    uint64_t r = 12345;

    String *dict = malloc((size_t)vocab * sizeof *dict);
    size_t dict_size = 0;
    for (long long i = 0; i < vocab; i++) {
        String w = {0};
        r = xs_next(r);
        long long len = 3 + (long long)xs_mod(r, 12);
        for (long long j = 0; j < len; j++) { r = xs_next(r); string_push(&w, (char)('a' + xs_mod(r, 26))); }
        dict[dict_size++] = w;
    }
    String text = {0};
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        uint64_t a = xs_mod(r, (uint64_t)vocab);
        const String *w = &dict[(size_t)((a * a) / (uint64_t)vocab)];
        string_append(&text, w->data, w->size);
        string_push(&text, ' ');
    }
    const size_t tl = text.size;
    StringView *words = NULL;
    size_t words_size = 0, words_cap = 0;
    for (size_t i = 0; i < tl; ) {
        size_t start = i;
        while (i < tl && text.data[i] != ' ') i++;
        if (words_size == words_cap) {
            words_cap = words_cap ? words_cap * 2 : 1;
            words = realloc(words, words_cap * sizeof *words);
        }
        words[words_size++] = (StringView){text.data + start, i - start};
        while (i < tl && text.data[i] == ' ') i++;
    }

    long long distinct = 0, total = 0;
    long long nslots = 16;
    while (nslots < vocab * 4) nslots *= 2;
    const long long mask = nslots - 1;
    typedef struct { StringView key; int32_t count; } Slot;
    Slot *slots = calloc((size_t)nslots, sizeof *slots);
    for (size_t i = 0; i < words_size; i++) {
        StringView w = words[i];
        long long idx = fnv(w) & mask;
        for (;;) {
            Slot *s = &slots[(size_t)idx];
            if (s->count == 0) { s->key = w; s->count = 1; distinct++; break; }
            if (s->key.size == w.size && memcmp(s->key.data, w.data, w.size) == 0) { s->count++; break; }
            idx = (idx + 1) & mask;
        }
    }
    for (long long i = 0; i < nslots; i++) {
        const Slot *s = &slots[i];
        if (s->count > 0) total += (long long)s->count * ((long long)s->key.size + (unsigned char)s->key.data[0]);
    }
    emit((long long)words_size);
    emit(distinct);
    emit(total);
    free(slots);
    free(words);
    free(text.data);
    for (size_t i = 0; i < dict_size; i++) free(dict[i].data);
    free(dict);
    return 0;
}
