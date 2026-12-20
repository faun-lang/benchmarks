// Scene: move nodes of a tree that turn and shift what is under them, placing every node anew each frame.
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define FRAMES 100
#define MOVES 100

// A turn by the angle whose cosine and sine are c and s, then a shift by x and y.
typedef struct {
    double c, s, x, y;
} Transform;

typedef struct Node {
    Transform local, world;
    int count;
    struct Node **children;
} Node;

static uint64_t state = 42;

// SplitMix64.
static uint64_t next(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

static Transform transform(uint64_t r) {
    double a = (double)(r % 64) - 31.5;
    double b = (double)((r >> 8) % 64) - 31.5;
    double length = sqrt(a * a + b * b);
    return (Transform){a / length, b / length, (double)((r >> 16) % 64) - 32.0,
                       (double)((r >> 24) % 64) - 32.0};
}

// `local` carried out, and then `parent`.
static Transform compose(Transform parent, Transform local) {
    return (Transform){
        parent.c * local.c - parent.s * local.s,
        parent.s * local.c + parent.c * local.s,
        parent.c * local.x - parent.s * local.y + parent.x,
        parent.s * local.x + parent.c * local.y + parent.y,
    };
}

static long nodes;

static Node *build(int depth) {
    uint64_t r = next();
    Node *node = malloc(sizeof *node);
    node->local = transform(r);
    node->count = depth > 0 ? 1 + (int)((r >> 32) % 4) : 0;
    node->children = malloc(node->count * sizeof *node->children);
    nodes++;
    for (int i = 0; i < node->count; i++) node->children[i] = build(depth - 1);
    return node;
}

static void free_tree(Node *node) {
    for (int i = 0; i < node->count; i++) free_tree(node->children[i]);
    free(node->children);
    free(node);
}

// Places the node and those under it, returning the sum of the whole parts of
// each one's x + y.
static long place(Node *node, Transform parent) {
    node->world = compose(parent, node->local);
    long sum = (long)(node->world.x + node->world.y);
    for (int i = 0; i < node->count; i++) sum += place(node->children[i], node->world);
    return sum;
}

int main(int argc, char **argv) {
    int depth = argc > 1 ? atoi(argv[1]) : 1;
    Node *root = build(depth);
    Transform identity = {1.0, 0.0, 0.0, 0.0};
    long total = 0;
    for (int frame = 0; frame < FRAMES; frame++) {
        for (int move = 0; move < MOVES; move++) {
            Node *node = root;
            for (uint64_t steps = next() % (depth + 1); steps > 0 && node->count > 0; steps--)
                node = node->children[next() % node->count];
            node->local = transform(next());
        }
        total += place(root, identity);
    }
    printf("%ld %ld\n", nodes, total);
    free_tree(root);
    return 0;
}
