// Nqueens: count the ways to place n queens on an n by n board, none attacking
// another, by extending every partial placement a row at a time.
// A C translation of Koka's test/bench/cpp/nqueens.cpp (Apache-2.0). As there, the
// placements are linked lists that share their tails, and nothing is freed.
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

// A placement: the column of the queen in each row, the latest first.
typedef struct Soln {
    int head;
    struct Soln *tail;
} Soln;

typedef struct Solns {
    Soln *head;
    struct Solns *tail;
} Solns;

static Soln *cons(int hd, Soln *tl) {
    Soln *l = malloc(sizeof *l);
    *l = (Soln){hd, tl};
    return l;
}

static Solns *cons_solns(Soln *hd, Solns *tl) {
    Solns *l = malloc(sizeof *l);
    *l = (Solns){hd, tl};
    return l;
}

static int len(Solns *xs) {
    int n = 0;
    for (; xs != NULL; xs = xs->tail) n++;
    return n;
}

static bool safe(int queen, Soln *xs) {
    int diag = 1;
    for (Soln *cur = xs; cur != NULL; cur = cur->tail) {
        int q = cur->head;
        if (queen == q || queen == q + diag || queen == q - diag) return false;
        diag++;
    }
    return true;
}

static Solns *append_safe(int k, Soln *soln, Solns *solns) {
    Solns *acc = solns;
    for (int n = k; n > 0; n--) {
        if (safe(n, soln)) acc = cons_solns(cons(n, soln), acc);
    }
    return acc;
}

static Solns *extend(int n, Solns *solns) {
    Solns *acc = NULL;
    for (Solns *cur = solns; cur != NULL; cur = cur->tail) {
        acc = append_safe(n, cur->head, acc);
    }
    return acc;
}

static Solns *find_solutions(int n) {
    Solns *acc = cons_solns(NULL, NULL);
    for (int k = 0; k < n; k++) acc = extend(n, acc);
    return acc;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: nqueens N\n");
        return 2;
    }
    int n = atoi(argv[1]);
    printf("%d\n", len(find_solutions(n)));
    return 0;
}
