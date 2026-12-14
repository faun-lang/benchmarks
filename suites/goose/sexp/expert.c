// S-expressions: write out a text, parse it into one array of nodes, and walk them four times.
// Goose's bench/cpp/sexp.cpp, VARIANT 1, in C (Apache-2.0): see the suite's README for what differs.
// Generate an s-expression text, parse it into a tree, walk it: see
// bench/goose/sexp.goose. Children are linked first-child / previous-sibling
// exactly as the Goose version does, so the walk order (and the checksum)
// agree.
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

static inline void emit(long long v) { printf("%lld\n", v); }

#ifndef DEPTH
#define DEPTH 4
#endif
static const int PASSES = 4;

static char *text = NULL;
static size_t text_size = 0, text_cap = 0;
static size_t pos = 0;

static void text_push_back(char c) {
    if (text_size == text_cap) {
        text_cap = text_cap ? text_cap * 2 : 1;
        text = realloc(text, text_cap);
    }
    text[text_size++] = c;
}

// --- generation --------------------------------------------------------------

static void emit_sym(uint64_t seed) {
    uint64_t r = seed;
    long long n = 3 + (long long)xs_mod(r, 12);
    for (long long i = 0; i < n; i++) { r = xs_next(r); text_push_back((char)('a' + xs_mod(r, 26))); }
}

static void emit_num(long long v) {
    if (v == 0) { text_push_back('0'); return; }
    char tmp[24];
    int k = 0;
    while (v > 0) { tmp[k++] = (char)('0' + v % 10); v /= 10; }
    while (k > 0) text_push_back(tmp[--k]);
}

static uint64_t gen(int depth, uint64_t seed) {
    uint64_t r = xs_next(seed);
    if (depth == 0 || xs_mod(r, 4) == 0) {
        if (xs_mod(r >> 8, 2) == 0) emit_sym(r);
        else emit_num((long long)xs_mod(r >> 16, 100000));
        text_push_back(' ');
        return r;
    }
    text_push_back('(');
    long long kids = 2 + (long long)xs_mod(r >> 24, 4);
    for (long long k = 0; k < kids; k++) r = gen(depth - 1, r);
    text_push_back(')');
    text_push_back(' ');
    return r;
}

static void skip_space(void) { while (pos < text_size && text[pos] == ' ') pos++; }

// --- parse and walk ----------------------------------------------------------

typedef struct {
    uint8_t kind;
    int32_t v;
    uint32_t off, len;                         // symbol text, into `text`
    uint32_t first, next;
} Node;
static Node *pool = NULL;
static size_t pool_size = 0, pool_cap = 0;
static uint32_t *roots = NULL;
static size_t roots_size = 0, roots_cap = 0;

static void pool_push_back(Node node) {
    if (pool_size == pool_cap) {
        pool_cap = pool_cap ? pool_cap * 2 : 1;
        pool = realloc(pool, pool_cap * sizeof *pool);
    }
    pool[pool_size++] = node;
}

static uint32_t parse_node(uint32_t prev) {
    skip_space();
    char c = text[pos];
    if (c == '(') {
        pos++;
        uint32_t chain = 0;
        for (;;) {
            skip_space();
            if (text[pos] == ')') { pos++; break; }
            chain = parse_node(chain);
        }
        pool_push_back((Node){ 2, 0, 0, 0, chain, prev });
        return (uint32_t)pool_size - 1;
    }
    size_t start = pos;
    if (c >= '0' && c <= '9') {
        long long v = 0;
        while (pos < text_size && text[pos] >= '0' && text[pos] <= '9') { v = v * 10 + (text[pos] - '0'); pos++; }
        pool_push_back((Node){ 1, (int32_t)v, 0, 0, 0, prev });
        return (uint32_t)pool_size - 1;
    }
    while (pos < text_size && text[pos] != ' ' && text[pos] != '(' && text[pos] != ')') pos++;
    pool_push_back((Node){ 0, 0, (uint32_t)start, (uint32_t)(pos - start), 0, prev });
    return (uint32_t)pool_size - 1;
}

static long long walk(uint32_t n, long long p);
static long long walk_chain(uint32_t c, long long p) { return c ? walk(c, p) + walk_chain(pool[c].next, p) : 0; }
static long long walk(uint32_t i, long long p) {
    const Node *n = &pool[i];
    switch (n->kind) {
        case 0: return n->len + (unsigned char)text[n->off] + p;
        case 1: return n->v ^ p;
        default: return 1 + walk_chain(n->first, p);
    }
}

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: sexp SIZE\n");
        return 2;
    }
    uint64_t seed = 12345;
    for (long long i = 0; i < n; i++) seed = gen(DEPTH, seed);
    pool_push_back((Node){ 1, 0, 0, 0, 0, 0 });    // index 0 is the null sentinel
    for (;;) {
        skip_space();
        if (pos >= text_size) break;
        if (roots_size == roots_cap) {
            roots_cap = roots_cap ? roots_cap * 2 : 1;
            roots = realloc(roots, roots_cap * sizeof *roots);
        }
        roots[roots_size++] = parse_node(0);
    }
    long long total = 0;
    for (long long p = 0; p < PASSES; p++)
        for (size_t i = 0; i < roots_size; i++)
            total += walk(roots[i], p);
    emit((long long)text_size);
    emit((long long)pool_size - 1);
    emit((long long)roots_size);
    emit(total);
    free(roots);
    free(pool);
    free(text);
    return 0;
}
