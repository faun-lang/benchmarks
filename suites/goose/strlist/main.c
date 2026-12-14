// String list: split a text into words that own their bytes, and scan them four times.
// Goose's bench/cpp/strlist.cpp, VARIANT 0, in C (Apache-2.0): see the suite's README for what differs.
// A list of strings: see bench/goose/strlist.goose.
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

// Matches goose's print(i64): decimal, one per line.
static inline void emit(long long v) { printf("%lld\n", v); }

// A string that owns its bytes, as std::string.
typedef struct {
    char *data;
    size_t size, cap;
} String;

static void push_back(String *s, char c) {
    if (s->size == s->cap) {
        s->cap = s->cap ? s->cap * 2 : 1;
        s->data = realloc(s->data, s->cap);
    }
    s->data[s->size++] = c;
}

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: strlist SIZE\n");
        return 2;
    }
    String text = {0};
    uint64_t r = 12345;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        long long wl = 3 + (long long)xs_mod(r, 18);
        for (long long j = 0; j < wl; j++) {
            r = xs_next(r);
            push_back(&text, (char)('a' + xs_mod(r, 26)));
        }
        push_back(&text, ' ');
    }
    long long total = 0, count = 0;
    const size_t tl = text.size;
    String *words = NULL;
    size_t words_size = 0, words_cap = 0;
    for (size_t i = 0; i < tl;) {
        size_t start = i;
        while (i < tl && text.data[i] != ' ') i++;
        if (words_size == words_cap) {
            words_cap = words_cap ? words_cap * 2 : 1;
            words = realloc(words, words_cap * sizeof *words);
        }
        String w = {malloc(i - start), i - start, i - start};
        memcpy(w.data, text.data + start, i - start);
        words[words_size++] = w;
        while (i < tl && text.data[i] == ' ') i++;
    }
    count = (long long)words_size;
    for (int p = 0; p < 4; p++)
        for (size_t k = 0; k < words_size; k++) {
            const String *w = &words[k];
            total += (long long)w->size + (unsigned char)w->data[0] + (unsigned char)w->data[w->size - 1];
        }
    emit(count);
    emit(total);
    for (size_t k = 0; k < words_size; k++) free(words[k].data);
    free(words);
    free(text.data);
    return 0;
}
