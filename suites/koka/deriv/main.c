// Deriv: differentiate x^x n times, simplifying as it goes, and count the leaves
// of each derivative.
// Koka's test/bench/cpp/deriv.cpp (Apache-2.0) in C: each class is a struct that
// starts with an Expr, and each `new` a function that allocates one. Changed to
// take the number of derivatives as an argument, where upstream fixes it at 10,
// and to exit 2 when given none. As there, nothing is freed.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef enum {
  Val,
  Var,
  Add,
  Mul,
  Pow,
  Ln
} Kind;

typedef struct {
  Kind kind;
} Expr;

typedef struct {
  Expr base;
  long value;
} ValExpr;

typedef struct {
  Expr base;
  const char* name;
} VarExpr;

typedef struct {
  Expr base;
  const Expr* expr;
} UnaryExpr;

typedef struct {
  Expr base;
  const Expr* left;
  const Expr* right;
} BinExpr;

static const Expr* new_ValExpr(long i) {
  ValExpr* e = malloc(sizeof(ValExpr));
  e->base.kind = Val;
  e->value = i;
  return &e->base;
}

static const Expr* new_VarExpr(const char* n) {
  VarExpr* e = malloc(sizeof(VarExpr));
  e->base.kind = Var;
  e->name = n;
  return &e->base;
}

static const Expr* new_UnaryExpr(Kind k, const Expr* x) {
  UnaryExpr* e = malloc(sizeof(UnaryExpr));
  e->base.kind = k;
  e->expr = x;
  return &e->base;
}

static const Expr* new_BinExpr(Kind k, const Expr* e1, const Expr* e2) {
  BinExpr* e = malloc(sizeof(BinExpr));
  e->base.kind = k;
  e->left = e1;
  e->right = e2;
  return &e->base;
}

static long pown(long x, long n) {
  if (n==0) return 1;
  else if (n == 1) return x;
  else {
    long y = pown(x, n/2);
    return (y * y * (n%2 == 0 ? 1 : x));
  }
}

static const Expr* add( const Expr* x, const Expr* y ) {
  if (x->kind == Val && y->kind == Val) {
    return new_ValExpr(((ValExpr*)x)->value + ((ValExpr*)y)->value);
  }
  else if (x->kind==Val && ((ValExpr*)x)->value==0) {
    return y;
  }
  else if (y->kind==Val && ((ValExpr*)y)->value==0) {
    return x;
  }
  else if (y->kind==Val) {
    return add(y,x);
  }
  else if (x->kind==Val && y->kind==Add && ((BinExpr*)y)->left->kind==Val) {
    long lval = ((ValExpr*)((BinExpr*)y)->left)->value;
    return add(new_ValExpr(((ValExpr*)x)->value + lval), ((BinExpr*)y)->right);
  }
  else if (y->kind==Add && ((BinExpr*)y)->left->kind==Val) {
    return add(((BinExpr*)y)->left,add(x,((BinExpr*)y)->right));
  }
  else if (x->kind==Add) {
    return add(((BinExpr*)x)->left,add(((BinExpr*)x)->right,y));
  }
  else {
    return new_BinExpr(Add,x,y);
  }
}

static const Expr* mul( const Expr* x, const Expr* y ) {
  if (x->kind == Val && y->kind == Val) {
    return new_ValExpr(((ValExpr*)x)->value * ((ValExpr*)y)->value);
  }
  else if (x->kind==Val && ((ValExpr*)x)->value==0) {
    return new_ValExpr(0);
  }
  else if (y->kind==Val && ((ValExpr*)y)->value==0) {
    return new_ValExpr(0);
  }
  else if (x->kind==Val && ((ValExpr*)x)->value==1) {
    return y;
  }
  else if (y->kind==Val && ((ValExpr*)y)->value==1) {
    return x;
  }
  else if (y->kind==Val) {
    return mul(y,x);
  }
  else if (x->kind==Val && y->kind==Mul && ((BinExpr*)y)->left->kind==Val) {
    long lval = ((ValExpr*)((BinExpr*)y)->left)->value;
    return mul(new_ValExpr(((ValExpr*)x)->value * lval), ((BinExpr*)y)->right);
  }
  else if (y->kind==Mul && ((BinExpr*)y)->left->kind==Val) {
    return mul(((BinExpr*)y)->left,mul(x,((BinExpr*)y)->right));
  }
  else if (x->kind==Mul) {
    return mul(((BinExpr*)x)->left,mul(((BinExpr*)x)->right,y));
  }
  else {
    return new_BinExpr(Mul,x,y);
  }
}

static const Expr* powr( const Expr* x, const Expr* y) {
  if (x->kind == Val && y->kind == Val) {
    return new_ValExpr( pown(((ValExpr*)x)->value,((ValExpr*)y)->value));
  }
  else if (y->kind==Val && ((ValExpr*)y)->value == 0) {
    return new_ValExpr(1);
  }
  else if (y->kind==Val && ((ValExpr*)y)->value == 1) {
    return x;
  }
  else if (x->kind==Val && ((ValExpr*)x)->value == 0) {
    return new_ValExpr(0);
  }
  else {
    return new_BinExpr(Pow,x,y);
  }
}

static const Expr* ln(const Expr* n) {
  if (n->kind == Val && ((ValExpr*)n)->value == 1) {
    return new_ValExpr(0);
  }
  else {
    return new_UnaryExpr(Ln,n);
  }
}

static const Expr* d( const char* x, const Expr* e) {
  if (e->kind == Val) {
    return new_ValExpr(0);
  }
  else if (e->kind==Var) {
    return new_ValExpr( strcmp(((VarExpr*)e)->name,x)==0 ? 1 : 0);
  }
  else if (e->kind==Add) {
    const Expr* f = ((BinExpr*)e)->left;
    const Expr* g = ((BinExpr*)e)->right;
    return add(d(x,f),d(x,g));
  }
  else if (e->kind==Mul) {
    const Expr* f = ((BinExpr*)e)->left;
    const Expr* g = ((BinExpr*)e)->right;
    return add(mul(f,d(x,g)),mul(g,d(x,f)));
  }
  else if (e->kind==Pow) {
    const Expr* f = ((BinExpr*)e)->left;
    const Expr* g = ((BinExpr*)e)->right;
    return  mul(powr(f,g),add(mul(mul(g,d(x,f)),powr(f,new_ValExpr(-1))),mul(ln(f),d(x,g))));
  }
  else { // if (e->kind==Ln) {
    const Expr* f = ((UnaryExpr*)e)->expr;
    return mul(d(x,f),powr(f,new_ValExpr(-1)));
  }
}

static long count( const Expr* e) {
  if (e->kind == Val) {
    return 1;
  }
  else if (e->kind==Var) {
    return 1;
  }
  else if (e->kind==Add) {
    const Expr* f = ((BinExpr*)e)->left;
    const Expr* g = ((BinExpr*)e)->right;
    return count(f) + count(g);
  }
  else if (e->kind==Mul) {
    const Expr* f = ((BinExpr*)e)->left;
    const Expr* g = ((BinExpr*)e)->right;
    return count(f) + count(g);
  }
  else if (e->kind==Pow) {
    const Expr* f = ((BinExpr*)e)->left;
    const Expr* g = ((BinExpr*)e)->right;
    return count(f) + count(g);
  }
  else { // if (e->kind==Ln) {
    const Expr* f = ((UnaryExpr*)e)->expr;
    return count(f);
  }
}

static const Expr* deriv(long i, const Expr* e) {
  const Expr* f = d("x",e);
  printf("%ld count: %ld\n", i+1, count(f));
  return f;
}

static const Expr* nest( long s, const Expr* e) {
  long n = s;
  while(n > 0) {
    e = deriv(s - n, e);
    n--;
  }
  return e;
}


int main(int argc, char ** argv) {
  char *end = "";
  if (argc < 2 || (strtol(argv[1], &end, 10), end == argv[1] || *end)) {
    fprintf(stderr, "usage: deriv N\n");
    return 2;
  }
  long n = atol(argv[1]);
  const Expr* x = new_VarExpr("x");
  const Expr* e = powr(x,x);
  nest(n,e);
  printf("done\n");
  return 0;
}
