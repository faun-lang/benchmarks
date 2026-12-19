// Deriv: differentiate x^x again and again, simplifying as it goes.
#include <stdio.h>
#include <stdlib.h>

typedef enum { NUM, X, ADD, MUL, POW, LN } Kind;

typedef struct Expr {
    Kind kind;
    union {
        long num;
        struct {
            struct Expr *left, *right;
        };
    };
} Expr;

// Expressions share their parts, so nothing is freed before the program ends.
static Expr *make(Kind kind, Expr *left, Expr *right) {
    Expr *e = malloc(sizeof *e);
    e->kind = kind;
    e->left = left;
    e->right = right;
    return e;
}

static Expr *num(long n) {
    Expr *e = malloc(sizeof *e);
    e->kind = NUM;
    e->num = n;
    return e;
}

static int is_num(const Expr *e, long n) { return e->kind == NUM && e->num == n; }

static Expr *add(Expr *f, Expr *g) {
    if (f->kind == NUM && g->kind == NUM) return num(f->num + g->num);
    if (is_num(f, 0)) return g;
    if (is_num(g, 0)) return f;
    if (g->kind == NUM) return add(g, f);
    if (g->kind == ADD && g->left->kind == NUM) {
        if (f->kind == NUM) return add(num(f->num + g->left->num), g->right);
        return add(g->left, add(f, g->right));
    }
    if (f->kind == ADD) return add(f->left, add(f->right, g));
    return make(ADD, f, g);
}

static Expr *mul(Expr *f, Expr *g) {
    if (f->kind == NUM && g->kind == NUM) return num(f->num * g->num);
    if (is_num(f, 0) || is_num(g, 0)) return num(0);
    if (is_num(f, 1)) return g;
    if (is_num(g, 1)) return f;
    if (g->kind == NUM) return mul(g, f);
    if (g->kind == MUL && g->left->kind == NUM) {
        if (f->kind == NUM) return mul(num(f->num * g->left->num), g->right);
        return mul(g->left, mul(f, g->right));
    }
    if (f->kind == MUL) return mul(f->left, mul(f->right, g));
    return make(MUL, f, g);
}

static Expr *power(Expr *f, Expr *g) {
    if (is_num(g, 0)) return num(1);
    if (is_num(g, 1)) return f;
    return make(POW, f, g);
}

static Expr *derivative(Expr *e) {
    Expr *f = e->left, *g = e->right;
    switch (e->kind) {
    case NUM: return num(0);
    case X: return num(1);
    case ADD: return add(derivative(f), derivative(g));
    case MUL: return add(mul(f, derivative(g)), mul(g, derivative(f)));
    case POW:
        return mul(e, add(mul(mul(g, derivative(f)), power(f, num(-1))),
                          mul(make(LN, f, NULL), derivative(g))));
    case LN: return mul(derivative(f), power(f, num(-1)));
    }
    return NULL;
}

static long leaves(const Expr *e) {
    switch (e->kind) {
    case NUM:
    case X: return 1;
    case LN: return leaves(e->left);
    default: return leaves(e->left) + leaves(e->right);
    }
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 5;
    Expr *x = make(X, NULL, NULL);
    Expr *e = power(x, x);
    for (int i = 0; i < n; i++) {
        e = derivative(e);
        printf("%ld\n", leaves(e));
    }
}
