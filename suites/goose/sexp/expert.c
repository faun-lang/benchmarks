// S-expressions: write out a text, parse it into one array of nodes, and walk them four times.
// A C translation of Goose's bench/cpp/sexp.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define DEPTH 4

typedef struct {
    char *bytes;
    size_t len, room;
} Text;

static void put(Text *text, char byte) {
    if (text->len == text->room) {
        text->room = text->room ? text->room * 2 : 16;
        text->bytes = realloc(text->bytes, text->room);
    }
    text->bytes[text->len++] = byte;
}

static Text text;
static size_t pos;

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static void put_symbol(uint64_t seed) {
    uint64_t r = seed;
    long long n = 3 + (long long)(r % 12);
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        put(&text, (char)('a' + r % 26));
    }
}

static void put_number(long long v) {
    char digits[24];
    int k = 0;
    do {
        digits[k++] = (char)('0' + v % 10);
        v /= 10;
    } while (v > 0);
    while (k > 0) put(&text, digits[--k]);
}

// One form written to the text: an atom, or a list of forms `depth` deep.
static uint64_t generate(int depth, uint64_t seed) {
    uint64_t r = xs_next(seed);
    if (depth == 0 || r % 4 == 0) {
        if ((r >> 8) % 2 == 0) put_symbol(r);
        else put_number((long long)((r >> 16) % 100000));
        put(&text, ' ');
        return r;
    }
    put(&text, '(');
    long long kids = 2 + (long long)((r >> 24) % 4);
    for (long long k = 0; k < kids; k++) r = generate(depth - 1, r);
    put(&text, ')');
    put(&text, ' ');
    return r;
}

static void skip_space(void) {
    while (pos < text.len && text.bytes[pos] == ' ') pos++;
}

static int in_symbol(char c) { return c != ' ' && c != '(' && c != ')'; }

enum { SYMBOL, NUMBER, LIST };

// A link is an index in the pool, and 0 is none. A symbol's name is where it
// is in the text. A list's children are linked from the last to the first.
typedef struct {
    uint8_t kind;
    int32_t v;
    uint32_t off, len;
    uint32_t first, next;
} Node;

static Node *pool;
static size_t pool_len, pool_room;

static uint32_t push(Node node) {
    if (pool_len == pool_room) {
        pool_room = pool_room ? pool_room * 2 : 16;
        pool = realloc(pool, pool_room * sizeof *pool);
    }
    pool[pool_len] = node;
    return (uint32_t)pool_len++;
}

static uint32_t parse_node(uint32_t prev) {
    skip_space();
    char c = text.bytes[pos];
    if (c == '(') {
        pos++;
        uint32_t chain = 0;
        for (;;) {
            skip_space();
            if (text.bytes[pos] == ')') {
                pos++;
                break;
            }
            chain = parse_node(chain);
        }
        return push((Node){.kind = LIST, .first = chain, .next = prev});
    }
    size_t start = pos;
    if (c >= '0' && c <= '9') {
        long long v = 0;
        while (pos < text.len && text.bytes[pos] >= '0' && text.bytes[pos] <= '9') v = v * 10 + (text.bytes[pos++] - '0');
        return push((Node){.kind = NUMBER, .v = (int32_t)v, .next = prev});
    }
    while (pos < text.len && in_symbol(text.bytes[pos])) pos++;
    return push((Node){.kind = SYMBOL, .off = (uint32_t)start, .len = (uint32_t)(pos - start), .next = prev});
}

static long long walk(uint32_t i, long long p);

static long long walk_chain(uint32_t c, long long p) {
    return c ? walk(c, p) + walk_chain(pool[c].next, p) : 0;
}

static long long walk(uint32_t i, long long p) {
    const Node *n = &pool[i];
    switch (n->kind) {
    case SYMBOL: return n->len + (unsigned char)text.bytes[n->off] + p;
    case NUMBER: return n->v ^ p;
    default: return 1 + walk_chain(n->first, p);
    }
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: sexp SIZE\n");
        return 2;
    }
    long long n = strtoll(argv[1], NULL, 10);
    uint64_t seed = 12345;
    for (long long i = 0; i < n; i++) seed = generate(DEPTH, seed);
    push((Node){.kind = NUMBER}); // Index 0 stands for no node.
    uint32_t *roots = NULL;
    size_t roots_len = 0, roots_room = 0;
    for (;;) {
        skip_space();
        if (pos >= text.len) break;
        if (roots_len == roots_room) {
            roots_room = roots_room ? roots_room * 2 : 16;
            roots = realloc(roots, roots_room * sizeof *roots);
        }
        roots[roots_len++] = parse_node(0);
    }
    long long total = 0;
    for (long long p = 0; p < 4; p++)
        for (size_t i = 0; i < roots_len; i++) total += walk(roots[i], p);
    printf("%zu\n%zu\n%zu\n%lld\n", text.len, pool_len - 1, roots_len, total);
    free(roots);
    free(pool);
    free(text.bytes);
    return 0;
}
