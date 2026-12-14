// Interpreter: build an expression tree, an allocation for each node, and evaluate it eight times.
// Goose's bench/cpp/interp.cpp, VARIANT 0, in C (Apache-2.0): see the suite's README for what differs.
// Expression-tree evaluation: see bench/goose/interp.goose. The dispatch
// mechanism is the point. The pass index enters at the leaves so the eight
// evaluations differ; otherwise clang hoists the pure call out of the loop.
// A class hierarchy with virtual eval and owning children: a vtable pointer per
// node and an allocation per node.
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

// Matches goose's print(i64): decimal, one per line.
static inline void emit(long long v) { printf("%lld\n", v); }

static const long long M = 1000003;

// The class hierarchy: each node starts with a pointer to its kind's table of
// virtual functions, eval and the destructor.
typedef struct Expr Expr;
typedef struct {
    long long (*eval)(const Expr *e, long long p);
    void (*destroy)(Expr *e);
} ExprVtable;
struct Expr { const ExprVtable *vt; };

typedef struct { Expr base; int32_t v; } Num;
typedef struct { Expr base; Expr *l, *r; } Add;
typedef struct { Expr base; Expr *l, *r; } Mul;
typedef struct { Expr base; Expr *of; } Neg;

static long long Num_eval(const Expr *e, long long p) { const Num *n = (const Num *)e; return (n->v + p) % M; }
static long long Add_eval(const Expr *e, long long p) { const Add *n = (const Add *)e;
    return (n->l->vt->eval(n->l, p) + n->r->vt->eval(n->r, p)) % M; }
static long long Mul_eval(const Expr *e, long long p) { const Mul *n = (const Mul *)e;
    return (n->l->vt->eval(n->l, p) * n->r->vt->eval(n->r, p)) % M; }
static long long Neg_eval(const Expr *e, long long p) { const Neg *n = (const Neg *)e;
    return (M - n->of->vt->eval(n->of, p)) % M; }

static void Num_destroy(Expr *e) { free(e); }
static void Add_destroy(Expr *e) { Add *n = (Add *)e; n->l->vt->destroy(n->l); n->r->vt->destroy(n->r); free(n); }
static void Mul_destroy(Expr *e) { Mul *n = (Mul *)e; n->l->vt->destroy(n->l); n->r->vt->destroy(n->r); free(n); }
static void Neg_destroy(Expr *e) { Neg *n = (Neg *)e; n->of->vt->destroy(n->of); free(n); }

static const ExprVtable Num_vt = {Num_eval, Num_destroy};
static const ExprVtable Add_vt = {Add_eval, Add_destroy};
static const ExprVtable Mul_vt = {Mul_eval, Mul_destroy};
static const ExprVtable Neg_vt = {Neg_eval, Neg_destroy};

typedef Expr *Ref;
static long long count = 0;

static Ref build(int depth, uint64_t seed) {
    uint64_t s = xs_next(seed);
    count++;
    if (depth == 0) { Num *n = calloc(1, sizeof *n); n->base.vt = &Num_vt; n->v = (int32_t)xs_mod(s, 1000); return &n->base; }
    uint64_t k = xs_mod(s, 8);
    if (k < 1) { Neg *n = calloc(1, sizeof *n); n->base.vt = &Neg_vt; n->of = build(depth - 1, s); return &n->base; }
    Ref a = build(depth - 1, s);
    Ref b = build(depth - 1, xs_next(s));
    if (k < 5) { Add *n = calloc(1, sizeof *n); n->base.vt = &Add_vt; n->l = a; n->r = b; return &n->base; }
    Mul *n = calloc(1, sizeof *n); n->base.vt = &Mul_vt; n->l = a; n->r = b; return &n->base;
}

int main(int argc, char **argv) {
    char *end;
    long long depth = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || depth < 0) {
        fprintf(stderr, "usage: interp SIZE\n");
        return 2;
    }
    long long total = 0, count_out = 0;
    Ref root = build((int)depth, 12345);
    count_out = count;
    for (long long p = 0; p < 8; p++) total = (total + root->vt->eval(root, p)) % M;
    emit(count_out);
    emit(total);
    root->vt->destroy(root);
    return 0;
}
