// Qsort: sort a hundred linked lists of random numbers with quicksort, each from a seed of its own.
// A C translation of Koka's test/fip/src/qsort/qsort-std.kk (Apache-2.0), changed to take its size as an argument,
// to sort a fixed hundred lists, round i's made from seed i, to hold unsigned 32-bit numbers, and to sort by relinking nodes.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct Node {
    uint32_t value;
    struct Node *next;
} Node;

static Node *rand_list(int n, uint32_t seed) {
    Node *head = NULL, **tail = &head;
    for (int i = 0; i < n; i++) {
        seed = 22695477u * seed + 1;
        Node *node = malloc(sizeof *node);
        node->value = seed;
        node->next = NULL;
        *tail = node;
        tail = &node->next;
    }
    return head;
}

// Sorts the list and puts it in front of `sorted`, all of whose numbers are
// at least as large as its own.
static Node *quicksort(Node *xs, Node *sorted) {
    if (!xs) return sorted;
    Node *pivot = xs;
    Node *lo = NULL, **lo_tail = &lo, *hi = NULL, **hi_tail = &hi;
    for (Node *y = xs->next; y; y = y->next) {
        if (y->value < pivot->value) {
            *lo_tail = y;
            lo_tail = &y->next;
        } else {
            *hi_tail = y;
            hi_tail = &y->next;
        }
    }
    *lo_tail = NULL;
    *hi_tail = NULL;
    pivot->next = quicksort(hi, sorted);
    return quicksort(lo, pivot);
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
    if (argc < 2) {
        fprintf(stderr, "usage: qsort SIZE\n");
        return 2;
    }
    int n = atoi(argv[1]);
    uint32_t total = 0;
    for (int i = 1; i <= 100; i++) {
        Node *ys = quicksort(rand_list(n, i), NULL);
        total += last(ys, 0);
        destroy(ys);
    }
    printf("total: %u\n", total);
    return 0;
}
