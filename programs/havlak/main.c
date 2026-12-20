// Havlak: find the loops of random control-flow graphs by Havlak's algorithm.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define OUTER_LOOPS 50

// A loop of ten blocks, three loops deep, as links between offsets from its first.
static const int base_loop[][2] = {
    {0, 1}, {1, 2}, {1, 3}, {2, 4}, {3, 4}, {4, 5}, {5, 6}, {5, 7},
    {6, 8}, {7, 8}, {8, 9}, {8, 5}, {4, 1}, {9, 0}, {9, 10},
};

typedef struct {
    int *items;
    int count, capacity;
} List;

static void push(List *list, int item) {
    if (list->count == list->capacity) {
        list->capacity = list->capacity ? 2 * list->capacity : 2;
        list->items = realloc(list->items, list->capacity * sizeof *list->items);
    }
    list->items[list->count++] = item;
}

static uint64_t state;

static uint64_t next_random(void) {
    state += 0x9e3779b97f4a7c15;
    uint64_t z = state;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

// The links of a round's graph, two numbers to a link: from and to.
static List links;

static void link(int from, int to) {
    push(&links, from);
    push(&links, to);
}

// A loop from block `at` holding base loops and loops like itself, nested at
// most five deep; returns the block after it.
static int nest(int at, int depth) {
    int top = at++;
    link(top, at);
    for (int children = 1 + next_random() % 6; children > 0; children--) {
        if (next_random() % 4 == 0 && depth < 5) {
            at = nest(at, depth + 1);
        } else {
            for (size_t i = 0; i < sizeof base_loop / sizeof *base_loop; i++) {
                link(at + base_loop[i][0], at + base_loop[i][1]);
            }
            at += 10;
        }
    }
    link(at, at + 1);
    link(at, top);
    return at + 1;
}

static int count;
static List *successors, *predecessors;

// Depth-first numbering: each block's number, the blocks in the order numbered,
// and the last number beneath each.
static int *number, *order, *last, numbered;

static void search(int at) {
    int here = numbered++;
    number[at] = here;
    order[here] = at;
    for (int i = 0; i < successors[at].count; i++) {
        int next = successors[at].items[i];
        if (number[next] < 0) search(next);
    }
    last[here] = numbered - 1;
}

static int *parent;

static int find(int x) {
    if (parent[x] != x) parent[x] = find(parent[x]);
    return parent[x];
}

// Adds the number of loops in the graph and the sum of their depths.
static void find_loops(uint64_t *loops, uint64_t *depths) {
    number = malloc(count * sizeof *number);
    order = malloc(count * sizeof *order);
    last = malloc(count * sizeof *last);
    for (int i = 0; i < count; i++) number[i] = -1;
    numbered = 0;
    search(0);

    // Each block's predecessors by number: back from beneath it, or other.
    List *back = calloc(count, sizeof *back), *other = calloc(count, sizeof *other);
    for (int w = 0; w < count; w++) {
        List predecessors_w = predecessors[order[w]];
        for (int i = 0; i < predecessors_w.count; i++) {
            int v = number[predecessors_w.items[i]];
            push(w <= v && v <= last[w] ? &back[w] : &other[w], v);
        }
    }

    parent = malloc(count * sizeof *parent);
    int *header = malloc(count * sizeof *header);
    bool *pooled = calloc(count, sizeof *pooled), *is_header = calloc(count, sizeof *is_header);
    for (int w = 0; w < count; w++) parent[w] = header[w] = w;
    for (int w = count - 1; w >= 0; w--) {
        List pool = {0};
        for (int i = 0; i < back[w].count; i++) {
            int v = back[w].items[i];
            if (v == w) {
                is_header[w] = true;
                continue;
            }
            int x = find(v);
            if (!pooled[x]) {
                pooled[x] = true;
                push(&pool, x);
            }
        }
        for (int i = 0; i < pool.count; i++) {
            List other_x = other[pool.items[i]];
            for (int j = 0; j < other_x.count; j++) {
                int y = find(other_x.items[j]);
                // A block outside the header's subtree would make the loop irreducible.
                if (y != w && w <= y && y <= last[w] && !pooled[y]) {
                    pooled[y] = true;
                    push(&pool, y);
                }
            }
        }
        if (pool.count > 0) is_header[w] = true;
        for (int i = 0; i < pool.count; i++) parent[pool.items[i]] = header[pool.items[i]] = w;
        free(pool.items);
    }

    // A header's own header was numbered before it, so its depth is known.
    int *depth = malloc(count * sizeof *depth);
    for (int w = 0; w < count; w++) {
        depth[w] = header[w] == w ? 1 : depth[header[w]] + 1;
        if (is_header[w]) {
            *loops += 1;
            *depths += depth[w];
        }
    }

    for (int w = 0; w < count; w++) {
        free(back[w].items);
        free(other[w].items);
    }
    free(back);
    free(other);
    free(number);
    free(order);
    free(last);
    free(parent);
    free(header);
    free(pooled);
    free(is_header);
    free(depth);
}

int main(int argc, char **argv) {
    int rounds = argc > 1 ? atoi(argv[1]) : 1;
    uint64_t loops = 0, depths = 0;
    for (int round = 0; round < rounds; round++) {
        links.count = 0;
        link(0, 2);
        int at = 2;
        for (int i = 0; i < OUTER_LOOPS; i++) at = nest(at, 1);
        link(at, 1);

        count = at + 1;
        successors = calloc(count, sizeof *successors);
        predecessors = calloc(count, sizeof *predecessors);
        for (int i = 0; i < links.count; i += 2) {
            push(&successors[links.items[i]], links.items[i + 1]);
            push(&predecessors[links.items[i + 1]], links.items[i]);
        }
        find_loops(&loops, &depths);
        for (int i = 0; i < count; i++) {
            free(successors[i].items);
            free(predecessors[i].items);
        }
        free(successors);
        free(predecessors);
    }
    printf("%llu %llu\n", (unsigned long long)loops, (unsigned long long)depths);
    free(links.items);
}
