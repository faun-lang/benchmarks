// Msort: sort a linked list of random numbers a hundred times with Haskell's merge sort.
// A C translation of Koka's test/fip/src/msort/msort-std.kk (Apache-2.0), changed to take its size as an argument,
// to sort the list a fixed hundred times, and to hold unsigned 32-bit numbers.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct Node {
    uint32_t value;
    struct Node *next;
} Node;

// A list of runs, each a sorted list.
typedef struct Run {
    Node *list;
    struct Run *next;
} Run;

static Node *cons(uint32_t value, Node *next) {
    Node *node = malloc(sizeof *node);
    node->value = value;
    node->next = next;
    return node;
}

static Run *run(Node *list, Run *next) {
    Run *r = malloc(sizeof *r);
    r->list = list;
    r->next = next;
    return r;
}

static Node *rand_list(int n, uint32_t seed) {
    Node *head = NULL, **tail = &head;
    for (int i = 0; i < n; i++) {
        seed = 22695477u * seed + 1;
        *tail = cons(seed, NULL);
        tail = &(*tail)->next;
    }
    return head;
}

static Node *reverse(Node *list) {
    Node *done = NULL;
    while (list) {
        Node *next = list->next;
        list->next = done;
        done = list;
        list = next;
    }
    return done;
}

// Copies the list into runs: each strictly descending run is reversed as it is
// copied, and each ascending one is copied backwards and then reversed.
static Run *sequences(const Node *xs) {
    Run *runs = NULL, **tail = &runs;
    while (xs) {
        Node *chain = cons(xs->value, NULL);
        const Node *b = xs->next;
        if (b && xs->value > b->value) {
            while (b && chain->value > b->value) {
                chain = cons(b->value, chain);
                b = b->next;
            }
        } else {
            while (b && chain->value <= b->value) {
                chain = cons(b->value, chain);
                b = b->next;
            }
            chain = reverse(chain);
        }
        *tail = run(chain, NULL);
        tail = &(*tail)->next;
        xs = b;
    }
    return runs;
}

static Node *merge(Node *xs, Node *ys) {
    Node *head = NULL, **tail = &head;
    while (xs && ys) {
        if (xs->value > ys->value) {
            *tail = ys;
            ys = ys->next;
        } else {
            *tail = xs;
            xs = xs->next;
        }
        tail = &(*tail)->next;
    }
    *tail = xs ? xs : ys;
    return head;
}

static Run *merge_pairs(Run *runs) {
    Run *r = runs;
    while (r && r->next) {
        Run *second = r->next;
        r->list = merge(r->list, second->list);
        r->next = second->next;
        free(second);
        r = r->next;
    }
    return runs;
}

static Node *merge_all(Run *runs) {
    if (!runs) return NULL;
    while (runs->next) runs = merge_pairs(runs);
    Node *list = runs->list;
    free(runs);
    return list;
}

static uint32_t last(const Node *list, uint32_t fallback) {
    for (; list; list = list->next) fallback = list->value;
    return fallback;
}

static void destroy(Node *list) {
    while (list) {
        Node *next = list->next;
        free(list);
        list = next;
    }
}

int main(int argc, char **argv) {
    char *end = "";
    if (argc < 2 || (strtol(argv[1], &end, 10), end == argv[1] || *end)) {
        fprintf(stderr, "usage: msort SIZE\n");
        return 2;
    }
    int n = atoi(argv[1]);
    Node *xs = rand_list(n, 13);
    uint32_t total = 0;
    for (int i = 0; i < 100; i++) {
        Node *ys = merge_all(sequences(xs));
        total += last(ys, 0);
        destroy(ys);
    }
    printf("total: %u\n", total);
    destroy(xs);
    return 0;
}
