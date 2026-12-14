// Cfold: n times, build a sum of 2^16 leaves, reassociate it to the right and fold
// its constants, and add up its value before and after.
// Koka's test/bench/cpp/cfold.cpp (Apache-2.0) in C: each class is a struct that
// starts with an Expr, and each `new` a function that allocates one. Changed to do
// the work of Koka's koka/cfold.kk `test`: n times at depth 16, n given as an
// argument, where upstream's `main` works once at depth 20, which needs a stack far
// deeper than the usual 8 MB. Round i starts the leaves' numbers from i where
// upstream starts from 1, so no round can be worked out before the program runs,
// and the two values are summed over the rounds and printed on lines of their own.
// const_folding folds its operands first, as the Koka does, where the C++ folds
// only at the root. Each node counts the trees that hold it, since they share their
// parts, so each round's trees are freed. A missing size exits 2.
#include <stdio.h>
#include <stdlib.h>

typedef enum {
  Val,
  Var,
  Add,
  Mul,
} Kind;

typedef struct {
  long rc;
  Kind kind;
} Expr;

typedef struct {
  Expr base;
  long value;
} ValExpr;

typedef struct {
  Expr base;
  long name;
} VarExpr;

typedef struct {
  Expr base;
  Expr* left;
  Expr* right;
} AddExpr;

typedef struct {
  Expr base;
  Expr* left;
  Expr* right;
} MulExpr;

static Expr* dup( Expr* e ) {
  e->rc++;
  return e;
}

static void drop( Expr* e ) {
  if (--e->rc > 0) return;
  if (e->kind == Add) {
    drop(((AddExpr*)e)->left);
    drop(((AddExpr*)e)->right);
  }
  else if (e->kind == Mul) {
    drop(((MulExpr*)e)->left);
    drop(((MulExpr*)e)->right);
  }
  free(e);
}

static Expr* new_ValExpr( long i ) {
  ValExpr* e = malloc(sizeof(ValExpr));
  e->base.rc = 1;
  e->base.kind = Val;
  e->value = i;
  return &e->base;
}

static Expr* new_VarExpr( long n ) {
  VarExpr* e = malloc(sizeof(VarExpr));
  e->base.rc = 1;
  e->base.kind = Var;
  e->name = n;
  return &e->base;
}

// A new node, which takes over the references `e1` and `e2`; so too new_MulExpr.
static Expr* new_AddExpr( Expr* e1, Expr* e2 ) {
  AddExpr* e = malloc(sizeof(AddExpr));
  e->base.rc = 1;
  e->base.kind = Add;
  e->left = e1;
  e->right = e2;
  return &e->base;
}

static Expr* new_MulExpr( Expr* e1, Expr* e2 ) {
  MulExpr* e = malloc(sizeof(MulExpr));
  e->base.rc = 1;
  e->base.kind = Mul;
  e->left = e1;
  e->right = e2;
  return &e->base;
}


static Expr* mk_expr( long n, long v ) {
  if (n==0) {
    if (v==0) return new_VarExpr(1);
         else return new_ValExpr(v);
  }
  else {
    return new_AddExpr(mk_expr(n-1,v+1),mk_expr(n-1,v == 0 ? 0 : v - 1));
  }
}

// Takes over the references `e1` and `e2`; so too append_mul.
static Expr* append_add( Expr* e1, Expr* e2 ) {
  if (e1->kind == Add) {
    const AddExpr* x = (AddExpr*)e1;
    Expr* res = new_AddExpr( dup(x->left), append_add(dup(x->right), e2));
    drop(e1);
    return res;
  }
  else {
    return new_AddExpr(e1,e2);
  }
}

static Expr* append_mul( Expr* e1, Expr* e2 ) {
  if (e1->kind == Mul) {
    const MulExpr* x = (MulExpr*)e1;
    Expr* res = new_MulExpr( dup(x->left), append_mul(dup(x->right), e2));
    drop(e1);
    return res;
  }
  else {
    return new_MulExpr(e1,e2);
  }
}

static Expr* reassoc( Expr* e ) {
  if (e->kind == Add) {
    const AddExpr* x = (AddExpr*)e;
    return append_add( reassoc(x->left), reassoc(x->right) );
  }
  else if (e->kind == Mul) {
    const MulExpr* x = (MulExpr*)e;
    return append_mul( reassoc(x->left), reassoc(x->right) );
  }
  else return dup(e);
}

static Expr* const_folding( Expr* e ) {
  if (e->kind == Add) {
    Expr* e1 = const_folding(((AddExpr*)e)->left);
    Expr* e2 = const_folding(((AddExpr*)e)->right);
    Expr* res;
    if (e1->kind == Val && e2->kind==Val) {
      res = new_ValExpr( ((ValExpr*)e1)->value + ((ValExpr*)e2)->value );
    }
    else if (e1->kind == Val && e2->kind==Add && ((AddExpr*)e2)->right->kind == Val) {
      AddExpr* b = (AddExpr*)e2;
      ValExpr* v = (ValExpr*)(b->right);
      res = new_AddExpr( new_ValExpr(((ValExpr*)e1)->value + v->value ), dup(b->left) );
    }
    else if (e1->kind == Val && e2->kind==Add && ((AddExpr*)e2)->left->kind == Val) {
      AddExpr* b = (AddExpr*)e2;
      ValExpr* v = (ValExpr*)(b->left);
      res = new_AddExpr( new_ValExpr(((ValExpr*)e1)->value + v->value ), dup(b->right) );
    }
    else {
      return new_AddExpr(e1,e2);
    }
    drop(e1);
    drop(e2);
    return res;
  }
  else if (e->kind == Mul) {
    Expr* e1 = const_folding(((MulExpr*)e)->left);
    Expr* e2 = const_folding(((MulExpr*)e)->right);
    Expr* res;
    if (e1->kind == Val && e2->kind==Val) {
      res = new_ValExpr( ((ValExpr*)e1)->value * ((ValExpr*)e2)->value );
    }
    else if (e1->kind == Val && e2->kind==Mul && ((MulExpr*)e2)->right->kind == Val) {
      MulExpr* b = (MulExpr*)e2;
      ValExpr* v = (ValExpr*)(b->right);
      res = new_MulExpr( new_ValExpr(((ValExpr*)e1)->value * v->value ), dup(b->left) );
    }
    else if (e1->kind == Val && e2->kind==Mul && ((MulExpr*)e2)->left->kind == Val) {
      MulExpr* b = (MulExpr*)e2;
      ValExpr* v = (ValExpr*)(b->left);
      res = new_MulExpr( new_ValExpr(((ValExpr*)e1)->value * v->value ), dup(b->right) );
    }
    else {
      return new_MulExpr(e1,e2);
    }
    drop(e1);
    drop(e2);
    return res;
  }
  else return dup(e);
}

static long eval( const Expr* e ) {
  if (e->kind == Var) {
    return 0;
  }
  else if (e->kind == Val) {
    return ((ValExpr*)e)->value;
  }
  else if (e->kind == Add) {
    return eval(((AddExpr*)e)->left) + eval(((AddExpr*)e)->right);
  }
  else if (e->kind == Mul) {
    return eval(((MulExpr*)e)->left) * eval(((MulExpr*)e)->right);
  }
  else {
    return 0;
  }
}


int main(int argc, char ** argv) {
  char *end = "";
  if (argc < 2 || (strtol(argv[1], &end, 10), end == argv[1] || *end)) {
    fprintf(stderr, "usage: cfold N\n");
    return 2;
  }
  long n = atol(argv[1]);
  long v1 = 0, v2 = 0;
  for (long i = 1; i <= n; i++) {
    Expr* e = mk_expr(16,i);
    v1 += eval(e);
    Expr* r = reassoc(e);
    Expr* f = const_folding(r);
    v2 += eval(f);
    drop(f);
    drop(r);
    drop(e);
  }
  printf("%ld\n%ld\n", v1, v2);
  return 0;
}
