// Records: build a log of events of four kinds, their text in a buffer of 15 bytes, and add it up four times.
// Goose's bench/cpp/records.cpp, VARIANT 2, in C (Apache-2.0): see the suite's README for what differs.
// Variant records: see bench/goose/records_var.goose. Every row here has to
// pad each element out to the largest variant; the string payload either adds
// an allocation (std::string) or forces a fixed-capacity buffer on everyone.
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

static String word(uint64_t seed) {
    String w = {0};
    uint64_t r = xs_next(seed);
    long long n = 4 + (long long)xs_mod(r, 12);
    for (long long i = 0; i < n; i++) { r = xs_next(r); push_back(&w, (char)('a' + xs_mod(r, 26))); }
    return w;
}

typedef struct {                              // The fixed-capacity stand-in.
    unsigned char len;
    char b[15];
} Buf;

static void set(Buf *buf, const String *s) { buf->len = (unsigned char)s->size; for (size_t i = 0; i < s->size; i++) buf->b[i] = s->data[i]; }

typedef struct { int32_t id; int16_t dx, dy; } Move;
typedef struct { int32_t id; Buf text; } Say;
typedef struct { int32_t id; uint8_t code; } Quit;
// std::variant<Tick, Move, Say, Quit>: the index of the one held, and a union
// of them. Tick holds nothing.
typedef struct {
    size_t index;
    union {
        Move move;
        Say say;
        Quit quit;
    };
} Event;

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: records SIZE\n");
        return 2;
    }
    Event *log = NULL;
    size_t log_size = 0, log_cap = 0;
    uint64_t r = 12345;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        uint64_t k = xs_mod(r, 8);
        int32_t id = (int32_t)xs_mod(r >> 3, 100000);
        Event e;
        if (k < 4) {
            int16_t dx = (int16_t)((long long)xs_mod(r >> 20, 201) - 100);
            int16_t dy = (int16_t)((long long)xs_mod(r >> 40, 201) - 100);
            e = (Event){.index = 1, .move = {id, dx, dy}};
        } else if (k < 6) {
            String t = word(r);
            Say s; s.id = id; set(&s.text, &t);
            e = (Event){.index = 2, .say = s};
            free(t.data);
        } else if (k < 7) {
            uint8_t code = (uint8_t)xs_mod(r >> 20, 256);
            e = (Event){.index = 3, .quit = {id, code}};
        } else {
            e = (Event){.index = 0};
        }
        if (log_size == log_cap) {
            log_cap = log_cap ? log_cap * 2 : 1;
            log = realloc(log, log_cap * sizeof *log);
        }
        log[log_size++] = e;
    }
    long long total = 0;
    for (int p = 0; p < 4; p++) {
        for (size_t i = 0; i < log_size; i++) {
            const Event *e = &log[i];
            switch (e->index) {
                case 0: total += 1; break;
                case 1: { const Move *m = &e->move; total += m->id + m->dx + m->dy; break; }
                case 2: { const Say *s = &e->say;
                          total += s->id + s->text.len + (unsigned char)s->text.b[0];
                          break; }
                default: { const Quit *q = &e->quit; total += q->id + q->code; break; }
            }
        }
    }
    emit((long long)log_size);
    emit(total);
    free(log);
    return 0;
}
