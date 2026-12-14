// Calc: make N small sums, a quarter of them damaged, parse each into a
// tree kept in one array that is emptied between sums, and work it out,
// counting the errors by kind.
// Goose's bench/cpp/calc.cpp, VARIANT 1, in C (Apache-2.0): see the suite's README for what differs.
// Many small expression parses with real error paths: see
// bench/goose/calc.goose. N arithmetic expressions are generated, one in four
// is damaged, and each is parsed by recursive descent into its own short-lived
// AST and evaluated in wrapping u64. What is on trial is the cost of the tree
// per input -- built and torn down N times -- and the cost of carrying an
// error out of the middle of the recursion.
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
static inline void emit_u(uint64_t v) { printf("%llu\n", (unsigned long long)v); }

static const int E_EOF = 1;
static const int E_PAREN = 2;
static const int E_TOKEN = 3;
static const int E_DIV0 = 4;

static char *text = NULL;                  // Reused across inputs: it is the input, not the subject.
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

static void emit_num(long long v) {
    if (v >= 10) text_push_back((char)('0' + v / 10));
    text_push_back((char)('0' + v % 10));
}

static uint64_t gen(long long depth, uint64_t seed) {
    uint64_t r = xs_next(seed);
    long long k = (long long)xs_mod(r, 8);
    if (depth == 0 || k == 0) { emit_num(1 + (long long)xs_mod(r >> 8, 99)); return r; }
    if (k == 1) { text_push_back('-'); return gen(depth - 1, r); }
    if (k == 2) {
        text_push_back('(');
        r = gen(depth - 1, r);
        text_push_back(')');
        return r;
    }
    r = gen(depth - 1, r);
    long long op = (long long)xs_mod(r >> 16, 4);
    text_push_back(' ');
    text_push_back(op == 0 ? '+' : op == 1 ? '-' : op == 2 ? '*' : '/');
    text_push_back(' ');
    return gen(depth - 1, xs_next(r));
}

// One in four inputs is damaged after generation.
static void corrupt(uint64_t seed) {
    long long kind = (long long)xs_mod(seed, 16);
    if (kind == 0) {
        size_t i = text_size;
        while (i > 0) {
            i--;
            if (text[i] == ')') { text[i] = ' '; return; }
        }
        text[0] = '#';
        return;
    }
    if (kind == 1) { text[(size_t)xs_mod(seed >> 8, (uint64_t)text_size)] = '#'; return; }
    if (kind == 2) { text_size = text_size / 2; return; }
    if (kind == 3) { text_push_back(' '); text_push_back('/'); text_push_back(' '); text_push_back('0'); }
}

static void skip(void) { while (pos < text_size && text[pos] == ' ') pos++; }

// --- parse and evaluate ------------------------------------------------------

typedef struct {
    uint8_t kind;                          // 0 Num, 1 Neg, 2 Paren, 3 Bin
    char op;
    int32_t v;
    uint32_t l, r;
} Expr;

static Expr *pool = NULL;                  // Cleared per input, capacity retained.
static size_t pool_size = 0, pool_cap = 0;

static uint32_t push(Expr e) {
    if (pool_size == pool_cap) {
        pool_cap = pool_cap ? pool_cap * 2 : 1;
        pool = realloc(pool, pool_cap * sizeof *pool);
    }
    pool[pool_size++] = e;
    return (uint32_t)pool_size - 1;
}

static int parse_expr(uint32_t *out);
static int parse_term(uint32_t *out);

static int parse_factor(uint32_t *out) {
    skip();
    if (pos >= text_size) return E_EOF;
    char c = text[pos];
    if (c >= '0' && c <= '9') {
        int64_t v = 0;
        while (pos < text_size && text[pos] >= '0' && text[pos] <= '9') { v = v * 10 + (text[pos] - '0'); pos++; }
        *out = push((Expr){ 0, 0, (int32_t)v, 0, 0 });
        return 0;
    }
    if (c == '-') {
        pos++;
        uint32_t f;
        int e = parse_factor(&f);
        if (e) return e;
        *out = push((Expr){ 1, 0, 0, f, 0 });
        return 0;
    }
    if (c != '(') return E_TOKEN;
    pos++;
    uint32_t inner;
    int e = parse_expr(&inner);
    if (e) return e;
    skip();
    if (pos >= text_size || text[pos] != ')') return E_PAREN;
    pos++;
    *out = push((Expr){ 2, 0, 0, inner, 0 });
    return 0;
}

static int parse_term(uint32_t *out) {
    uint32_t lhs;
    int e = parse_factor(&lhs);
    if (e) return e;
    for (;;) {
        skip();
        if (pos >= text_size || (text[pos] != '*' && text[pos] != '/')) break;
        char op = text[pos];
        pos++;
        uint32_t rhs;
        e = parse_factor(&rhs);
        if (e) return e;
        lhs = push((Expr){ 3, op, 0, lhs, rhs });
    }
    *out = lhs;
    return 0;
}

static int parse_expr(uint32_t *out) {
    uint32_t lhs;
    int e = parse_term(&lhs);
    if (e) return e;
    for (;;) {
        skip();
        if (pos >= text_size || (text[pos] != '+' && text[pos] != '-')) break;
        char op = text[pos];
        pos++;
        uint32_t rhs;
        e = parse_term(&rhs);
        if (e) return e;
        lhs = push((Expr){ 3, op, 0, lhs, rhs });
    }
    *out = lhs;
    return 0;
}

// Unsigned, so overflow wraps identically in every language.
static int eval(uint32_t i, uint64_t *out) {
    const Expr *e = &pool[i];
    if (e->kind == 0) { *out = (uint64_t)(int64_t)e->v; return 0; }
    if (e->kind == 1) {
        uint64_t a;
        int r = eval(e->l, &a);
        if (r) return r;
        *out = 0ull - a;
        return 0;
    }
    if (e->kind == 2) return eval(e->l, out);
    uint64_t a, b;
    int r = eval(e->l, &a);
    if (r) return r;
    r = eval(e->r, &b);
    if (r) return r;
    if (e->op == '+') { *out = a + b; return 0; }
    if (e->op == '-') { *out = a - b; return 0; }
    if (e->op == '*') { *out = a * b; return 0; }
    if (b == 0) return E_DIV0;
    *out = a / b;
    return 0;
}

// One input: the whole tree is released by resetting the arena's length.
static int run_one(uint64_t *out) {
    pool_size = 0;
    pos = 0;
    uint32_t root;
    int e = parse_expr(&root);
    if (e) return e;
    skip();
    if (pos != text_size) return E_TOKEN;
    return eval(root, out);
}

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: calc SIZE\n");
        return 2;
    }
    uint64_t seed = 12345;
    long long ok = 0, chars = 0;
    long long errs[5] = { 0, 0, 0, 0, 0 };
    uint64_t sum = 0;
    for (long long i = 0; i < n; i++) {
        seed = xs_next(seed);
        text_size = 0;
        long long depth = 3 + (long long)xs_mod(seed, 4);
        uint64_t s = gen(depth, seed >> 8);
        corrupt(s);
        chars += (long long)text_size;
        uint64_t v = 0;
        int err = run_one(&v);
        if (err == 0) { ok++; sum = sum * 31 + v; } else { errs[err] += 1; }
    }
    emit(chars);
    emit(ok);
    emit(errs[E_EOF]);
    emit(errs[E_PAREN]);
    emit(errs[E_TOKEN]);
    emit(errs[E_DIV0]);
    emit_u(sum);
    free(pool);
    free(text);
    return 0;
}
