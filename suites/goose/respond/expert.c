// Respond: for each of N requests write a response as JSON straight into
// one buffer used again and again, without building the response itself.
// Goose's bench/cpp/respond.cpp, VARIANT 1, in C (Apache-2.0): see the suite's README for what differs.
// A web service's hot loop: see bench/goose/respond.goose (and
// respond_stream.goose for the streaming shape). Per request, build a
// response -- an id, a user name, a list of line items -- render it as JSON,
// checksum the bytes with FNV-1a and throw everything away. One name in eight
// carries a quote or a backslash, so the escaping path is real.
#include <stdbool.h>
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
// Matches goose's print(u64): the wrapped hash checksums pass 2^63.
static inline void emit_u(uint64_t v) { printf("%llu\n", (unsigned long long)v); }

// std::string: bytes that grow as they are written to.
typedef struct { char *data; size_t size, cap; } String;

static void str_push(String *s, char c) {
    if (s->size == s->cap) {
        s->cap = s->cap ? s->cap * 2 : 1;
        s->data = realloc(s->data, s->cap);
    }
    s->data[s->size++] = c;
}

static void str_append(String *s, const char *p, size_t len) {
    if (s->size + len > s->cap) {
        while (s->size + len > s->cap) s->cap = s->cap ? s->cap * 2 : 1;
        s->data = realloc(s->data, s->cap);
    }
    memcpy(s->data + s->size, p, len);
    s->size += len;
}

static void str_add(String *s, const char *text) { str_append(s, text, strlen(text)); }

static uint64_t fnv(const String *s) {
    uint64_t h = 0xcbf29ce484222325ull;
    for (size_t i = 0; i < s->size; i++) h = (h ^ (unsigned char)s->data[i]) * 0x100000001b3ull;
    return h;
}

static String out;                         // One buffer for the whole run.

static void emit_int(String *o, long long v) {
    char buf[24];
    int len = snprintf(buf, sizeof buf, "%lld", v);
    str_append(o, buf, (size_t)len);
}

static void emit_name(String *o, uint64_t seed) {
    uint64_t r = xs_next(seed);
    long long n = 3 + (long long)xs_mod(r, 8);
    bool odd = xs_mod(r >> 8, 8) == 0;
    str_push(o, '"');
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        if (odd && i == 1) {
            str_push(o, '\\');
            str_push(o, xs_mod(r, 2) == 0 ? '"' : '\\');
        } else {
            str_push(o, (char)('a' + xs_mod(r, 26)));
        }
    }
    str_push(o, '"');
}

static void emit_sku(String *o, uint64_t seed) {
    uint64_t r = xs_next(seed);
    str_push(o, '"');
    str_push(o, (char)('A' + xs_mod(r, 26)));
    str_push(o, (char)('A' + xs_mod(r >> 8, 26)));
    for (int i = 0; i < 4; i++) { r = xs_next(r); str_push(o, (char)('0' + xs_mod(r, 10))); }
    str_push(o, '"');
}

// One request: rendered as it is generated, into the buffer of the last one.
static uint64_t handle(uint64_t seed, long long *len) {
    uint64_t r0 = xs_next(seed);
    long long n = 1 + (long long)xs_mod(r0, 8);
    out.size = 0;
    str_add(&out, "{\"id\":");
    emit_int(&out, (long long)xs_mod(r0 >> 4, 1000000));
    str_add(&out, ",\"user\":");
    emit_name(&out, r0 >> 8);
    str_add(&out, ",\"items\":[");
    long long total = 0;
    uint64_t r = r0 >> 16;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        if (i > 0) str_push(&out, ',');
        long long qty = 1 + (long long)xs_mod(r >> 8, 5);
        long long price = 100 + (long long)xs_mod(r >> 16, 99900);
        str_add(&out, "{\"sku\":");
        emit_sku(&out, r);
        str_add(&out, ",\"qty\":");
        emit_int(&out, qty);
        str_add(&out, ",\"price\":");
        emit_int(&out, price);
        str_push(&out, '}');
        total += qty * price;
    }
    str_add(&out, "],\"total\":");
    emit_int(&out, total);
    str_push(&out, '}');
    *len = (long long)out.size;
    return fnv(&out);
}

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: respond SIZE\n");
        return 2;
    }
    uint64_t seed = 12345, h = 0;
    long long bytes = 0;
    for (long long i = 0; i < n; i++) {
        seed = xs_next(seed);
        long long l = 0;
        uint64_t hh = handle(seed, &l);
        h = h ^ (hh * 31 + (uint64_t)i);
        bytes += l;
    }
    emit(n);
    emit(bytes);
    emit_u(h);
    free(out.data);
    return 0;
}
