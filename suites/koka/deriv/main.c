// Deriv: differentiate x^x n times, simplifying as it goes, and count the leaves
// of each derivative.
// A C translation of Koka's test/bench/cpp/deriv.cpp (Apache-2.0), changed to take
// the number of derivatives as an argument. As there, a node is allocated for each
// new expression and never freed, since derivatives share their parts. `pown`
// is a loop.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef enum { VAL, VAR, ADD, MUL, POW, LN } Kind;

typedef struct Expr {
    Kind kind;
    long value;        // VAL
    const char *name;  // VAR
    const struct Expr *left, *right;  // ADD, MUL, POW; LN has only `left`
} Expr;

static const Expr *val(long i) {
    Expr *e = malloc(sizeof *e);
    *e = (Expr){.kind = VAL, .value = i};
    return e;
}

static const Expr *var(const char *name) {
    Expr *e = malloc(sizeof *e);
    *e = (Expr){.kind = VAR, .name = name};
    return e;
}

static const Expr *bin(Kind k, const Expr *l, const Expr *r) {
    Expr *e = malloc(sizeof *e);
    *e = (Expr){.kind = k, .left = l, .right = r};
    return e;
}

static int is_val(const Expr *e, long i) { return e->kind == VAL && e->value == i; }

// `x` to the `n`th. A power of two numbers never arises here; a negative one
// would give 0.
static long pown(long x, long n) {
    long r = 1;
    if (n < 0) return 0;
    while (n-- > 0) r *= x;
    return r;
}

static const Expr *add(const Expr *x, const Expr *y) {
    if (x->kind == VAL && y->kind == VAL) return val(x->value + y->value);
    if (is_val(x, 0)) return y;
    if (is_val(y, 0)) return x;
    if (y->kind == VAL) return add(y, x);
    if (x->kind == VAL && y->kind == ADD && y->left->kind == VAL)
        return add(val(x->value + y->left->value), y->right);
    if (y->kind == ADD && y->left->kind == VAL) return add(y->left, add(x, y->right));
    if (x->kind == ADD) return add(x->left, add(x->right, y));
    return bin(ADD, x, y);
}

static const Expr *mul(const Expr *x, const Expr *y) {
    if (x->kind == VAL && y->kind == VAL) return val(x->value * y->value);
    if (is_val(x, 0)) return val(0);
    if (is_val(y, 0)) return val(0);
    if (is_val(x, 1)) return y;
    if (is_val(y, 1)) return x;
    if (y->kind == VAL) return mul(y, x);
    if (x->kind == VAL && y->kind == MUL && y->left->kind == VAL)
        return mul(val(x->value * y->left->value), y->right);
    if (y->kind == MUL && y->left->kind == VAL) return mul(y->left, mul(x, y->right));
    if (x->kind == MUL) return mul(x->left, mul(x->right, y));
    return bin(MUL, x, y);
}

static const Expr *powr(const Expr *x, const Expr *y) {
    if (x->kind == VAL && y->kind == VAL) return val(pown(x->value, y->value));
    if (is_val(y, 0)) return val(1);
    if (is_val(y, 1)) return x;
    if (is_val(x, 0)) return val(0);
    return bin(POW, x, y);
}

static const Expr *ln(const Expr *n) {
    if (is_val(n, 1)) return val(0);
    return bin(LN, n, NULL);
}

static const Expr *d(const char *x, const Expr *e) {
    const Expr *f = e->left, *g = e->right;
    switch (e->kind) {
    case VAL:
        return val(0);
    case VAR:
        return val(strcmp(e->name, x) == 0 ? 1 : 0);
    case ADD:
        return add(d(x, f), d(x, g));
    case MUL:
        return add(mul(f, d(x, g)), mul(g, d(x, f)));
    case POW:
        return mul(powr(f, g),
                   add(mul(mul(g, d(x, f)), powr(f, val(-1))), mul(ln(f), d(x, g))));
    case LN:
        return mul(d(x, f), powr(f, val(-1)));
    }
    return NULL;
}

static long count(const Expr *e) {
    switch (e->kind) {
    case VAL:
    case VAR:
        return 1;
    case LN:
        return count(e->left);
    default:
        return count(e->left) + count(e->right);
    }
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: deriv N\n");
        return 2;
    }
    long n = strtol(argv[1], NULL, 10);
    const Expr *x = var("x");
    const Expr *e = powr(x, x);
    for (long i = 0; i < n; i++) {
        e = d("x", e);
        printf("%ld count: %ld\n", i + 1, count(e));
    }
    printf("done\n");
    return 0;
}
