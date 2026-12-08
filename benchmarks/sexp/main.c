// S-expressions: write out a text, parse it into nodes allocated one by one, and walk them four times.
// A C translation of Goose's bench/cpp/sexp.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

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

// A list's children are linked from the last to the first, each to the one
// before it, so that a node is whole when it is made.
typedef struct Node {
    enum { SYMBOL, NUMBER, LIST } kind;
    char *name;
    size_t name_len;
    int32_t v;
    struct Node *first, *next;
} Node;

static long long node_count;

static Node *parse_node(Node *prev) {
    skip_space();
    Node *n = malloc(sizeof *n);
    *n = (Node){.next = prev};
    node_count++;
    char c = text.bytes[pos];
    if (c == '(') {
        pos++;
        Node *chain = NULL;
        for (;;) {
            skip_space();
            if (text.bytes[pos] == ')') {
                pos++;
                break;
            }
            chain = parse_node(chain);
        }
        n->kind = LIST;
        n->first = chain;
        return n;
    }
    size_t start = pos;
    if (c >= '0' && c <= '9') {
        long long v = 0;
        while (pos < text.len && text.bytes[pos] >= '0' && text.bytes[pos] <= '9') v = v * 10 + (text.bytes[pos++] - '0');
        n->kind = NUMBER;
        n->v = (int32_t)v;
        return n;
    }
    while (pos < text.len && in_symbol(text.bytes[pos])) pos++;
    n->kind = SYMBOL;
    n->name_len = pos - start;
    n->name = malloc(n->name_len);
    memcpy(n->name, text.bytes + start, n->name_len);
    return n;
}

static long long walk(const Node *n, long long p);

static long long walk_chain(const Node *c, long long p) {
    return c ? walk(c, p) + walk_chain(c->next, p) : 0;
}

static long long walk(const Node *n, long long p) {
    switch (n->kind) {
    case SYMBOL: return (long long)n->name_len + (unsigned char)n->name[0] + p;
    case NUMBER: return n->v ^ p;
    default: return 1 + walk_chain(n->first, p);
    }
}

static void destroy(Node *n) {
    if (!n) return;
    destroy(n->first);
    destroy(n->next);
    free(n->name);
    free(n);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: sexp SIZE\n");
        return 2;
    }
    long long n = strtoll(argv[1], NULL, 10);
    uint64_t seed = 12345;
    for (long long i = 0; i < n; i++) seed = generate(DEPTH, seed);
    Node **roots = NULL;
    size_t roots_len = 0, roots_room = 0;
    for (;;) {
        skip_space();
        if (pos >= text.len) break;
        if (roots_len == roots_room) {
            roots_room = roots_room ? roots_room * 2 : 16;
            roots = realloc(roots, roots_room * sizeof *roots);
        }
        roots[roots_len++] = parse_node(NULL);
    }
    long long total = 0;
    for (long long p = 0; p < 4; p++)
        for (size_t i = 0; i < roots_len; i++) total += walk(roots[i], p);
    printf("%zu\n%lld\n%zu\n%lld\n", text.len, node_count, roots_len, total);
    for (size_t i = 0; i < roots_len; i++) destroy(roots[i]);
    free(roots);
    free(text.bytes);
    return 0;
}
