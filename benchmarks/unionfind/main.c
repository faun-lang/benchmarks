// Unionfind: join n nodes in four passes of unions by rank with path compression, then count those that are not roots.
// A C translation of Lean 4's tests/bench/unionfind_clean.lean (Apache-2.0), changed to drop the fuel Lean needs to see that a walk ends.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef size_t Node;

typedef struct {
    Node find;
    uint32_t rank;
} NodeData;

typedef struct {
    NodeData *data;
    size_t size;
} UfData;

static size_t capacity(const UfData *s) { return s->size; }

// The entry of `n`'s root, every node on the way pointed at it.
static NodeData find_entry(UfData *s, Node n) {
    NodeData e = s->data[n];
    if (e.find == n) return e;
    NodeData e1 = find_entry(s, e.find);
    s->data[n] = e1;
    return e1;
}

static Node find(UfData *s, Node n) { return find_entry(s, n).find; }

static Node mk(UfData *s) {
    Node n = capacity(s);
    s->data[s->size++] = (NodeData){.find = n, .rank = 1};
    return n;
}

static void merge(UfData *s, Node n1, Node n2) {
    NodeData r1 = find_entry(s, n1);
    NodeData r2 = find_entry(s, n2);
    if (r1.find == r2.find) return;
    if (r1.rank < r2.rank) {
        s->data[r1.find] = (NodeData){.find = r2.find};
    } else if (r1.rank == r2.rank) {
        s->data[r1.find] = (NodeData){.find = r2.find};
        s->data[r2.find] = (NodeData){.find = r2.find, .rank = r2.rank + 1};
    } else {
        s->data[r2.find] = (NodeData){.find = r1.find};
    }
}

static void mk_nodes(UfData *s, size_t n) {
    for (size_t i = 0; i < n; i++) mk(s);
}

// Each node joined with the one `d` after it.
static void merge_pack(UfData *s, size_t d) {
    for (Node n = 0; n + d < capacity(s); n++) merge(s, n, n + d);
}

// How many nodes are not their own root.
static size_t num_eqs(UfData *s) {
    size_t r = 0;
    for (Node n = 0; n < capacity(s); n++) {
        if (find(s, n) != n) r++;
    }
    return r;
}

static size_t test(UfData *s, size_t n) {
    mk_nodes(s, n);
    merge_pack(s, 50000);
    merge_pack(s, 10000);
    merge_pack(s, 5000);
    merge_pack(s, 1000);
    return num_eqs(s);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: unionfind N\n");
        return 2;
    }
    size_t n = strtoull(argv[1], NULL, 10);
    if (n < 2) {
        printf("Error : input must be greater than 1\n");
        return 1;
    }
    UfData s = {.data = malloc(n * sizeof(NodeData)), .size = 0};
    printf("ok %zu\n", test(&s, n));
    free(s.data);
    return 0;
}
