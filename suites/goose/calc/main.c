// Calc: make N small sums, a quarter of them damaged, parse each into a
// tree of nodes allocated one at a time and work it out, counting the
// errors by kind.
// Goose's bench/cpp/calc.cpp, VARIANT 0, in C (Apache-2.0): see the suite's README for what differs.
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

// Where the C++ throws, the code is set here and every level returns at once,
// freeing what it had built.
static int err = 0;

typedef struct Expr {
    uint8_t kind;                          // 0 Num, 1 Neg, 2 Paren, 3 Bin
    char op;
    int64_t v;
    struct Expr *l, *r;
} Expr;

static Expr *new_expr(void) {
    Expr *n = malloc(sizeof *n);
    *n = (Expr){0};
    return n;
}

static void free_expr(Expr *e) {
    if (!e) return;
    free_expr(e->r);
    free_expr(e->l);
    free(e);
}

static Expr *parse_expr(void);
static Expr *parse_term(void);

static Expr *parse_factor(void) {
    skip();
    if (pos >= text_size) { err = E_EOF; return NULL; }
    char c = text[pos];
    if (c >= '0' && c <= '9') {
        int64_t v = 0;
        while (pos < text_size && text[pos] >= '0' && text[pos] <= '9') { v = v * 10 + (text[pos] - '0'); pos++; }
        Expr *n = new_expr();
        n->kind = 0;
        n->v = v;
        return n;
    }
    if (c == '-') {
        pos++;
        Expr *f = parse_factor();
        if (!f) return NULL;
        Expr *n = new_expr();
        n->kind = 1;
        n->l = f;
        return n;
    }
    if (c != '(') { err = E_TOKEN; return NULL; }
    pos++;
    Expr *e = parse_expr();
    if (!e) return NULL;
    skip();
    if (pos >= text_size || text[pos] != ')') { free_expr(e); err = E_PAREN; return NULL; }
    pos++;
    Expr *n = new_expr();
    n->kind = 2;
    n->l = e;
    return n;
}

static Expr *parse_term(void) {
    Expr *lhs = parse_factor();
    if (!lhs) return NULL;
    for (;;) {
        skip();
        if (pos >= text_size || (text[pos] != '*' && text[pos] != '/')) break;
        char op = text[pos];
        pos++;
        Expr *rhs = parse_factor();
        if (!rhs) { free_expr(lhs); return NULL; }
        Expr *n = new_expr();
        n->kind = 3;
        n->op = op;
        n->l = lhs;
        n->r = rhs;
        lhs = n;
    }
    return lhs;
}

static Expr *parse_expr(void) {
    Expr *lhs = parse_term();
    if (!lhs) return NULL;
    for (;;) {
        skip();
        if (pos >= text_size || (text[pos] != '+' && text[pos] != '-')) break;
        char op = text[pos];
        pos++;
        Expr *rhs = parse_term();
        if (!rhs) { free_expr(lhs); return NULL; }
        Expr *n = new_expr();
        n->kind = 3;
        n->op = op;
        n->l = lhs;
        n->r = rhs;
        lhs = n;
    }
    return lhs;
}

// Unsigned, so overflow wraps identically in every language.
static uint64_t eval(const Expr *e) {
    switch (e->kind) {
        case 0: return (uint64_t)e->v;
        case 1: return 0ull - eval(e->l);
        case 2: return eval(e->l);
        default: {
            uint64_t a = eval(e->l);
            if (err) return 0;
            uint64_t b = eval(e->r);
            if (err) return 0;
            if (e->op == '+') return a + b;
            if (e->op == '-') return a - b;
            if (e->op == '*') return a * b;
            if (b == 0) { err = E_DIV0; return 0; }
            return a / b;
        }
    }
}

// One input: its tree is destroyed on the way out however the input ends.
static int run_one(uint64_t *out) {
    err = 0;
    pos = 0;
    Expr *root = parse_expr();
    if (!root) return err;
    skip();
    if (pos != text_size) { free_expr(root); return E_TOKEN; }
    uint64_t v = eval(root);
    free_expr(root);
    if (err) return err;
    *out = v;
    return 0;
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
    free(text);
    return 0;
}
