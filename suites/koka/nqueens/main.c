// Nqueens: count the ways to place n queens on an n by n board, none attacking
// another, by extending every partial placement a row at a time.
// Koka's test/bench/cpp/nqueens.cpp (Apache-2.0) in C: its template list<T> is
// two structs, list_int and list_list, each with its own Cons. Changed to exit 2
// when given no size, where upstream runs size 13.
// Note: does not free memory as that is difficult to do
// since many subsolutions are shared
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct list_int {
  int head;
  struct list_int* tail;
} list_int;

typedef struct list_list {
  list_int* head;
  struct list_list* tail;
} list_list;

list_int* Cons_int( int hd, list_int* tl ) {
  list_int* xs = malloc(sizeof(list_int));
  xs->head = hd;
  xs->tail = tl;
  return xs;
}

list_list* Cons_list( list_int* hd, list_list* tl ) {
  list_list* xs = malloc(sizeof(list_list));
  xs->head = hd;
  xs->tail = tl;
  return xs;
}

int len(list_list* xs) {
  int n = 0;
  while(xs != NULL) {
    n++;
    xs = xs->tail;
  }
  return n;
}

bool safe( int queen, list_int* xs ) {
  list_int* cur = xs;
  int diag = 1;
  while(cur != NULL) {
    int q = cur->head;
    if (queen == q || queen == (q+diag) || queen == (q-diag)) {
      return false;
    }
    diag++;
    cur = cur->tail;
  }
  return true;
}

list_list* append_safe( int k, list_int* soln, list_list* solns ) {
  list_list* acc = solns;
  int n = k;
  while(n > 0) {
    if (safe(n,soln)) {
      acc = Cons_list(Cons_int(n,soln),acc);
    }
    n--;
  }
  return acc;
}

list_list* extend( int n, list_list* solns ) {
  list_list* acc = NULL;
  list_list* cur = solns;
  while(cur != NULL) {
    list_int* soln = cur->head;
    acc = append_safe(n,soln,acc);
    cur = cur->tail;
  }
  return acc;
}

list_list* find_solutions( int n ) {
  int k = 0;
  list_list* acc = Cons_list(NULL,NULL);
  while(k < n) {
    acc = extend(n,acc);
    k++;
  }
  return acc;
}

int nqueens(int n) {
  return len(find_solutions(n));
}

int main(int argc, char ** argv) {
    char *end = "";
    if (argc < 2 || (strtol(argv[1], &end, 10), end == argv[1] || *end)) {
      fprintf(stderr, "usage: nqueens N\n");
      return 2;
    }
    int n = atoi(argv[1]);
    printf("%d\n", nqueens(n));
    return 0;
}
