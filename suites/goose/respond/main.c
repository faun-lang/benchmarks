// Respond: for each of N requests build a response, a name and a list of
// items that each own a string, write it as JSON into new text, and free
// them all.
// Goose's bench/cpp/respond.cpp, VARIANT 0, in C (Apache-2.0): see the suite's README for what differs.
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

// std::to_string, appended.
static void str_add_int(String *s, long long v) {
    char buf[24];
    int len = snprintf(buf, sizeof buf, "%lld", v);
    str_append(s, buf, (size_t)len);
}

static uint64_t fnv(const String *s) {
    uint64_t h = 0xcbf29ce484222325ull;
    for (size_t i = 0; i < s->size; i++) h = (h ^ (unsigned char)s->data[i]) * 0x100000001b3ull;
    return h;
}

typedef struct { String sku; int qty, price; } Item;
typedef struct { Item *data; size_t size, cap; } Items;
typedef struct { int64_t id; String user; Items items; } Resp;

// A user name of 3..10 letters; one in eight carries a quote or a backslash.
static String name_of(uint64_t seed) {
    String s = { 0 };
    uint64_t r = xs_next(seed);
    long long n = 3 + (long long)xs_mod(r, 8);
    bool odd = xs_mod(r >> 8, 8) == 0;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        if (odd && i == 1) str_push(&s, xs_mod(r, 2) == 0 ? '"' : '\\');
        else str_push(&s, (char)('a' + xs_mod(r, 26)));
    }
    return s;
}

// A stock keeping unit: two letters and four digits.
static String sku_of(uint64_t seed) {
    String s = { 0 };
    uint64_t r = xs_next(seed);
    str_push(&s, (char)('A' + xs_mod(r, 26)));
    str_push(&s, (char)('A' + xs_mod(r >> 8, 26)));
    for (int i = 0; i < 4; i++) { r = xs_next(r); str_push(&s, (char)('0' + xs_mod(r, 10))); }
    return s;
}

static Items make_items(uint64_t seed, long long n) {
    Items t = { 0 };
    uint64_t r = seed;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        if (t.size == t.cap) {
            t.cap = t.cap ? t.cap * 2 : 1;
            t.data = realloc(t.data, t.cap * sizeof *t.data);
        }
        t.data[t.size++] = (Item) { sku_of(r), (int)(1 + xs_mod(r >> 8, 5)), (int)(100 + xs_mod(r >> 16, 99900)) };
    }
    return t;
}

static void free_resp(Resp *resp) {
    for (size_t i = 0; i < resp->items.size; i++) free(resp->items.data[i].sku.data);
    free(resp->items.data);
    free(resp->user.data);
}

static void emit_str(String *out, const String *s) {
    str_push(out, '"');
    for (size_t i = 0; i < s->size; i++) {
        char c = s->data[i];
        if (c == '"' || c == '\\') str_push(out, '\\');
        str_push(out, c);
    }
    str_push(out, '"');
}

static String render(const Resp *resp) {
    String out = { 0 };
    str_add(&out, "{\"id\":");
    str_add_int(&out, resp->id);
    str_add(&out, ",\"user\":");
    emit_str(&out, &resp->user);
    str_add(&out, ",\"items\":[");
    long long total = 0;
    bool first = true;
    for (size_t i = 0; i < resp->items.size; i++) {
        const Item *it = &resp->items.data[i];
        if (!first) str_push(&out, ',');
        first = false;
        str_add(&out, "{\"sku\":");
        emit_str(&out, &it->sku);
        str_add(&out, ",\"qty\":");
        str_add_int(&out, it->qty);
        str_add(&out, ",\"price\":");
        str_add_int(&out, it->price);
        str_push(&out, '}');
        total += (long long)it->qty * it->price;
    }
    str_add(&out, "],\"total\":");
    str_add_int(&out, total);
    str_push(&out, '}');
    return out;
}

// One request: the response object and its rendering are both temporaries.
static uint64_t handle(uint64_t seed, long long *len) {
    uint64_t r = xs_next(seed);
    long long n = 1 + (long long)xs_mod(r, 8);
    Resp resp = { (int64_t)xs_mod(r >> 4, 1000000), name_of(r >> 8), make_items(r >> 16, n) };
    String out = render(&resp);
    *len = (long long)out.size;
    uint64_t h = fnv(&out);
    free(out.data);
    free_resp(&resp);
    return h;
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
    return 0;
}
