// Calc: make N small sums, a quarter of them damaged, parse each into a
// tree kept in one array that is emptied between sums, and work it out,
// counting the errors by kind.
// A C translation of Goose's bench/cpp/calc.cpp (Apache-2.0), its arena and
// error codes row, changed to take its size as an argument.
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

typedef struct {
    uint8_t kind;
    char op;
    int32_t value;
    uint32_t left, right;
} Expr;

enum { NUM, NEG, PAREN, BIN };

// The nodes of the sum being read, its storage kept for the next.
static Expr *pool;
static size_t pool_count, pool_room;

static uint32_t node(Expr expr) {
    if (pool_count == pool_room) pool = realloc(pool, (pool_room = pool_room ? pool_room * 2 : 16) * sizeof *pool);
    pool[pool_count] = expr;
    return (uint32_t)pool_count++;
}

static int parse_expr(uint32_t *out);

static int parse_factor(uint32_t *out) {
    skip();
    if (pos >= length) return E_EOF;
    char c = text[pos];
    if (c >= '0' && c <= '9') {
        int64_t value = 0;
        for (; pos < length && text[pos] >= '0' && text[pos] <= '9'; pos++) value = value * 10 + (text[pos] - '0');
        *out = node((Expr){NUM, 0, (int32_t)value, 0, 0});
        return 0;
    }
    uint32_t inner;
    int error;
    if (c == '-') {
        pos++;
        if ((error = parse_factor(&inner))) return error;
        *out = node((Expr){NEG, 0, 0, inner, 0});
        return 0;
    }
    if (c != '(') return E_TOKEN;
    pos++;
    if ((error = parse_expr(&inner))) return error;
    skip();
    if (pos >= length || text[pos] != ')') return E_PAREN;
    pos++;
    *out = node((Expr){PAREN, 0, 0, inner, 0});
    return 0;
}

// Operands of `parse_operand` joined by either of the two operators `ops`.
static int parse_chain(uint32_t *out, int (*parse_operand)(uint32_t *), const char *ops) {
    uint32_t left, right;
    int error = parse_operand(&left);
    if (error) return error;
    for (;;) {
        skip();
        if (pos >= length || (text[pos] != ops[0] && text[pos] != ops[1])) break;
        char op = text[pos++];
        if ((error = parse_operand(&right))) return error;
        left = node((Expr){BIN, op, 0, left, right});
    }
    *out = left;
    return 0;
}

static int parse_term(uint32_t *out) {
    return parse_chain(out, parse_factor, "*/");
}

static int parse_expr(uint32_t *out) {
    return parse_chain(out, parse_term, "+-");
}

// In unsigned arithmetic, which wraps alike in every language.
static int eval(uint32_t at, uint64_t *out) {
    const Expr *expr = &pool[at];
    if (expr->kind == NUM) {
        *out = (uint64_t)(int64_t)expr->value;
        return 0;
    }
    if (expr->kind == PAREN) return eval(expr->left, out);
    uint64_t a, b;
    int error = eval(expr->left, &a);
    if (error) return error;
    if (expr->kind == NEG) {
        *out = 0 - a;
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

// One sum: emptying the pool drops the last one's tree.
static int run_one(uint64_t *out) {
    pool_count = 0;
    pos = 0;
    uint32_t root;
    int error = parse_expr(&root);
    if (error) return error;
    skip();
    if (pos != length) return E_TOKEN;
    return eval(root, out);
}

static void finish(void) {
    free(pool);
}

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
