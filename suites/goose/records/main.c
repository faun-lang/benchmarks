// Records: build a log of events of four kinds, and add it up four times.
// Goose's bench/cpp/records.cpp, VARIANT 0, in C (Apache-2.0): see the suite's README for what differs.
// Variant records: see bench/goose/records_var.goose.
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

// A class with virtual functions: each object starts with a pointer to its
// class's table of them.
typedef struct Base Base;
typedef struct {
    void (*destroy)(Base *);
    long long (*contrib)(const Base *);
} BaseVtable;
struct Base { const BaseVtable *vtable; };

static void destroy(Base *b) { free(b); }

typedef struct { Base base; } Tick;
static long long tick_contrib(const Base *b) { (void)b; return 1; }
static const BaseVtable tick_vtable = {destroy, tick_contrib};

typedef struct { Base base; int32_t id; int16_t dx, dy; } Move;
static long long move_contrib(const Base *b) {
    const Move *m = (const Move *)b;
    return m->id + m->dx + m->dy;
}
static const BaseVtable move_vtable = {destroy, move_contrib};

typedef struct { Base base; int32_t id; String text; } Say;
static long long say_contrib(const Base *b) {
    const Say *s = (const Say *)b;
    return s->id + (long long)s->text.size + (unsigned char)s->text.data[0];
}
static void say_destroy(Base *b) {
    free(((Say *)b)->text.data);
    free(b);
}
static const BaseVtable say_vtable = {say_destroy, say_contrib};

typedef struct { Base base; int32_t id; uint8_t code; } Quit;
static long long quit_contrib(const Base *b) {
    const Quit *q = (const Quit *)b;
    return q->id + q->code;
}
static const BaseVtable quit_vtable = {destroy, quit_contrib};

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: records SIZE\n");
        return 2;
    }
    Base **log = NULL;
    size_t log_size = 0, log_cap = 0;
    uint64_t r = 12345;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        uint64_t k = xs_mod(r, 8);
        int32_t id = (int32_t)xs_mod(r >> 3, 100000);
        Base *e;
        if (k < 4) {
            int16_t dx = (int16_t)((long long)xs_mod(r >> 20, 201) - 100);
            int16_t dy = (int16_t)((long long)xs_mod(r >> 40, 201) - 100);
            Move *m = malloc(sizeof *m); m->base.vtable = &move_vtable; m->id = id; m->dx = dx; m->dy = dy;
            e = &m->base;
        } else if (k < 6) {
            String t = word(r);
            Say *s = malloc(sizeof *s); s->base.vtable = &say_vtable; s->id = id; s->text = t;
            e = &s->base;
        } else if (k < 7) {
            uint8_t code = (uint8_t)xs_mod(r >> 20, 256);
            Quit *q = malloc(sizeof *q); q->base.vtable = &quit_vtable; q->id = id; q->code = code;
            e = &q->base;
        } else {
            Tick *t = malloc(sizeof *t); t->base.vtable = &tick_vtable;
            e = &t->base;
        }
        if (log_size == log_cap) {
            log_cap = log_cap ? log_cap * 2 : 1;
            log = realloc(log, log_cap * sizeof *log);
        }
        log[log_size++] = e;
    }
    long long total = 0;
    for (int p = 0; p < 4; p++) {
        for (size_t i = 0; i < log_size; i++) total += log[i]->vtable->contrib(log[i]);
    }
    emit((long long)log_size);
    emit(total);
    for (size_t i = 0; i < log_size; i++) log[i]->vtable->destroy(log[i]);
    free(log);
    return 0;
}
