// Calc: make N small sums, a quarter of them damaged, parse each into a
// tree of nodes allocated one at a time and work it out, counting the
// errors by kind.
// A C translation of Goose's bench/cpp/calc.cpp (Apache-2.0), its unique_ptr
// row, changed to take its size as an argument. That row throws its errors;
// C has no exceptions, so here an error code is returned through every
// level, and each level frees what it had built.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// What can be wrong with a sum, 0 being nothing.
enum { E_EOF = 1, E_PAREN, E_TOKEN, E_DIV0 };

// The sum being read, its storage used again for the next.
static char *text;
static size_t length, room, pos;
// Every node ever built, those of bad sums among them.

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static void put(char c) {
    if (length == room) text = realloc(text, room = room ? room * 2 : 64);
    text[length++] = c;
}

// Write an expression at most `depth` deep, returning the seed left.
static uint64_t gen(int depth, uint64_t seed) {
    uint64_t r = xs_next(seed), kind = r % 8;
    if (depth == 0 || kind == 0) {
        uint64_t number = 1 + (r >> 8) % 99;
        if (number >= 10) put('0' + number / 10);
        put('0' + number % 10);
        return r;
    }
    if (kind == 1) {
        put('-');
        return gen(depth - 1, r);
    }
    if (kind == 2) {
        put('(');
        r = gen(depth - 1, r);
        put(')');
        return r;
    }
    r = gen(depth - 1, r);
    put(' ');
    put("+-*/"[(r >> 16) % 4]);
    put(' ');
    return gen(depth - 1, xs_next(r));
}

// Damage one sum in four.
static void corrupt(uint64_t seed) {
    switch (seed % 16) {
    case 0:
        for (size_t i = length; i-- > 0;) {
            if (text[i] == ')') {
                text[i] = ' ';
                return;
            }
        }
        text[0] = '#';
        return;
    case 1: text[(seed >> 8) % length] = '#'; return;
    case 2: length /= 2; return;
    case 3:
        for (const char *c = " / 0"; *c; c++) put(*c);
    }
}

static void skip(void) {
    while (pos < length && text[pos] == ' ') pos++;
}

typedef struct Expr {
    enum { NUM, NEG, PAREN, BIN } kind;
    char op;
    int64_t value;
    struct Expr *left, *right;
} Expr;

static Expr *node(int kind, char op, int64_t value, Expr *left, Expr *right) {
    Expr *expr = malloc(sizeof *expr);
    *expr = (Expr){kind, op, value, left, right};
    return expr;
}

static void free_expr(Expr *expr) {
    if (!expr) return;
    free_expr(expr->left);
    free_expr(expr->right);
    free(expr);
}

static int parse_expr(Expr **out);

static int parse_factor(Expr **out) {
    skip();
    if (pos >= length) return E_EOF;
    char c = text[pos];
    if (c >= '0' && c <= '9') {
        int64_t value = 0;
        for (; pos < length && text[pos] >= '0' && text[pos] <= '9'; pos++) value = value * 10 + (text[pos] - '0');
        *out = node(NUM, 0, value, NULL, NULL);
        return 0;
    }
    Expr *inner;
    int error;
    if (c == '-') {
        pos++;
        if ((error = parse_factor(&inner))) return error;
        *out = node(NEG, 0, 0, inner, NULL);
        return 0;
    }
    if (c != '(') return E_TOKEN;
    pos++;
    if ((error = parse_expr(&inner))) return error;
    skip();
    if (pos >= length || text[pos] != ')') {
        free_expr(inner);
        return E_PAREN;
    }
    pos++;
    *out = node(PAREN, 0, 0, inner, NULL);
    return 0;
}

// Operands of `parse_operand` joined by either of the two operators `ops`.
static int parse_chain(Expr **out, int (*parse_operand)(Expr **), const char *ops) {
    Expr *left, *right;
    int error = parse_operand(&left);
    if (error) return error;
    for (;;) {
        skip();
        if (pos >= length || (text[pos] != ops[0] && text[pos] != ops[1])) break;
        char op = text[pos++];
        if ((error = parse_operand(&right))) {
            free_expr(left);
            return error;
        }
        left = node(BIN, op, 0, left, right);
    }
    *out = left;
    return 0;
}

static int parse_term(Expr **out) {
    return parse_chain(out, parse_factor, "*/");
}

static int parse_expr(Expr **out) {
    return parse_chain(out, parse_term, "+-");
}

// In unsigned arithmetic, which wraps alike in every language.
static int eval(const Expr *expr, uint64_t *out) {
    if (expr->kind == NUM) {
        *out = (uint64_t)expr->value;
        return 0;
    }
    uint64_t a, b;
    int error = eval(expr->left, &a);
    if (error) return error;
    if (expr->kind == NEG) {
        *out = 0 - a;
        return 0;
    }
    if (expr->kind == PAREN) {
        *out = a;
        return 0;
    }
    if ((error = eval(expr->right, &b))) return error;
    switch (expr->op) {
    case '+': *out = a + b; return 0;
    case '-': *out = a - b; return 0;
    case '*': *out = a * b; return 0;
    }
    if (b == 0) return E_DIV0;
    *out = a / b;
    return 0;
}

// One sum: its tree is freed however it ends.
static int run_one(uint64_t *out) {
    pos = 0;
    Expr *root;
    int error = parse_expr(&root);
    if (error) return error;
    skip();
    error = pos != length ? E_TOKEN : eval(root, out);
    free_expr(root);
    return error;
}

static void finish(void) {}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: calc EXPRESSIONS\n");
        return 2;
    }
    long long n = strtoll(argv[1], NULL, 10), ok = 0, chars = 0, errors[5] = {0};
    uint64_t seed = 12345, sum = 0;
    for (long long i = 0; i < n; i++) {
        seed = xs_next(seed);
        length = 0;
        corrupt(gen(3 + seed % 4, seed >> 8));
        chars += length;
        uint64_t value = 0;
        int error = run_one(&value);
        if (error) {
            errors[error]++;
        } else {
            ok++;
            sum = sum * 31 + value;
        }
    }
    printf("%lld\n%lld\n", chars, ok);
    printf("%lld\n%lld\n%lld\n%lld\n", errors[E_EOF], errors[E_PAREN], errors[E_TOKEN], errors[E_DIV0]);
    printf("%llu\n", (unsigned long long)sum);
    free(text);
    finish();
    return 0;
}
