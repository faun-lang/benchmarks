// String list: split a text into words kept as where each starts and ends, and scan them four times.
// Goose's bench/cpp/strlist.cpp, VARIANT 2, in C (Apache-2.0): see the suite's README for what differs.
// A list of strings: see bench/goose/strlist.goose.
// Flat offsets into the text buffer: no per-word object at all.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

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

// A growing array of offsets, as std::vector<uint32_t>.
typedef struct {
    uint32_t *data;
    size_t size, cap;
} Offsets;

static void push_back_u32(Offsets *v, uint32_t x) {
    if (v->size == v->cap) {
        v->cap = v->cap ? v->cap * 2 : 1;
        v->data = realloc(v->data, v->cap * sizeof *v->data);
    }
    v->data[v->size++] = x;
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
    Offsets offs = {0};  // start of each word, plus a tail
    for (size_t i = 0; i < tl;) {
        size_t start = i;
        while (i < tl && text.data[i] != ' ') i++;
        push_back_u32(&offs, (uint32_t)start);
        push_back_u32(&offs, (uint32_t)i);
        while (i < tl && text.data[i] == ' ') i++;
    }
    count = (long long)(offs.size / 2);
    for (int p = 0; p < 4; p++)
        for (size_t k = 0; k < offs.size; k += 2) {
            uint32_t s = offs.data[k], e = offs.data[k + 1];
            total += (long long)(e - s) + (unsigned char)text.data[s] + (unsigned char)text.data[e - 1];
        }
    emit(count);
    emit(total);
    free(offs.data);
    free(text.data);
    return 0;
}
