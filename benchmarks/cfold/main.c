// Cfold: n times, build a sum of 2^16 leaves, reassociate it to the right and fold
// its constants, and add up its value before and after.
// A C translation of Koka's test/bench/cpp/cfold.cpp (Apache-2.0), changed to do
// the work of Koka's koka/cfold.kk `test`: n times at depth 16, n given as an
// argument. Upstream's `main` works once at depth 20, which needs a stack far
// deeper than the usual 8 MB. Round i starts the leaves' numbers from i where
// upstream starts from 1, so no round can be worked out before the program
// runs, and the two values are summed over the rounds and printed on lines of
// their own. Constants are folded all the way down as in the Koka, where the
// C++ folds only at the root. Nodes count the trees that hold
// them, since the trees share their parts, so each round's trees are freed.
#include <stdio.h>
#include <stdlib.h>

typedef enum { VAR, VAL, ADD, MUL } Kind;

typedef struct Expr {
    long rc;
    Kind kind;
    long value;  // VAR, VAL
    struct Expr *left, *right;  // ADD, MUL
} Expr;

static Expr *share(Expr *e) {
    e->rc++;
    return e;
}

static void drop(Expr *e) {
    if (--e->rc == 0) {
        if (e->kind == ADD || e->kind == MUL) {
            drop(e->left);
            drop(e->right);
        }
        free(e);
    }
}

static Expr *leaf(Kind k, long value) {
    Expr *e = malloc(sizeof *e);
    *e = (Expr){.rc = 1, .kind = k, .value = value};
    return e;
}

// A new node, which takes over the references `l` and `r`.
static Expr *bin(Kind k, Expr *l, Expr *r) {
    Expr *e = malloc(sizeof *e);
    *e = (Expr){.rc = 1, .kind = k, .left = l, .right = r};
    return e;
}

static Expr *mk_expr(long n, long v) {
    if (n == 0) {
        if (v == 0) return leaf(VAR, 1);
        return leaf(VAL, v);
    }
    return bin(ADD, mk_expr(n - 1, v + 1), mk_expr(n - 1, v == 0 ? 0 : v - 1));
}

// `e1` with `e2` at the end of its spine of `k`; takes over both references.
static Expr *append(Kind k, Expr *e1, Expr *e2) {
    if (e1->kind != k) return bin(k, e1, e2);
    Expr *res = bin(k, share(e1->left), append(k, share(e1->right), e2));
    drop(e1);
    return res;
}

static Expr *reassoc(Expr *e) {
    if (e->kind == ADD || e->kind == MUL)
        return append(e->kind, reassoc(e->left), reassoc(e->right));
    return share(e);
}

static long apply(Kind k, long a, long b) { return k == ADD ? a + b : a * b; }

static Expr *cfold(Expr *e) {
    if (e->kind != ADD && e->kind != MUL) return share(e);
    Kind k = e->kind;
    Expr *e1 = cfold(e->left);
    Expr *e2 = cfold(e->right);
    Expr *res;
    if (e1->kind == VAL && e2->kind == VAL) {
        res = leaf(VAL, apply(k, e1->value, e2->value));
    } else if (e1->kind == VAL && e2->kind == k && e2->right->kind == VAL) {
        res = bin(k, leaf(VAL, apply(k, e1->value, e2->right->value)), share(e2->left));
    } else if (e1->kind == VAL && e2->kind == k && e2->left->kind == VAL) {
        res = bin(k, leaf(VAL, apply(k, e1->value, e2->left->value)), share(e2->right));
    } else {
        return bin(k, e1, e2);
    }
    drop(e1);
    drop(e2);
    return res;
}

static long eval(const Expr *e) {
    switch (e->kind) {
    case VAR:
        return 0;
    case VAL:
        return e->value;
    case ADD:
        return eval(e->left) + eval(e->right);
    case MUL:
        return eval(e->left) * eval(e->right);
    }
    return 0;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: cfold N\n");
        return 2;
    }
    long n = strtol(argv[1], NULL, 10);
    long v1 = 0, v2 = 0;
    for (long i = 1; i <= n; i++) {
        Expr *e = mk_expr(16, i);
        v1 += eval(e);
        Expr *r = reassoc(e);
        Expr *f = cfold(r);
        v2 += eval(f);
        drop(f);
        drop(r);
        drop(e);
    }
    printf("%ld\n%ld\n", v1, v2);
    return 0;
}
