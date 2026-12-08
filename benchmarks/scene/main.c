// Scene: build a tree of nodes that each own a list of their children,
// then for 16 frames move some and work out where every node is.
// A C translation of Goose's bench/cpp/scene.cpp (Apache-2.0), its
// unique_ptr children row, changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

enum { FRAMES = 16, MAX_KIDS = 4 };

typedef struct {
    float x, y, z;
} Vec3;

// A rotation and then a move.
typedef struct {
    float m[9];
    Vec3 t;
} Transform;

static const Transform IDENTITY = {{1, 0, 0, 0, 1, 0, 0, 0, 1}, {0, 0, 0}};

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

// A node's own transform, picked by `r`: a turn of some quarters about one
// axis, and a move of whole numbers.
static Transform local(uint64_t r) {
    static const float COS[] = {1, 0, -1, 0}, SIN[] = {0, 1, 0, -1};
    float c = COS[(r >> 8) % 4], s = SIN[(r >> 8) % 4];
    Transform made = {.t = {(float)((r >> 16) % 9), (float)((r >> 24) % 9), (float)((r >> 32) % 9)}};
    const float turns[3][9] = {
        {1, 0, 0, 0, c, -s, 0, s, c},
        {c, 0, s, 0, 1, 0, -s, 0, c},
        {c, -s, 0, s, c, 0, 0, 0, 1},
    };
    for (int i = 0; i < 9; i++) made.m[i] = turns[r % 3][i];
    return made;
}

// `l` within `p`, written to `w`.
static void compose(const Transform *p, const Transform *l, Transform *w) {
    for (int i = 0; i < 3; i++) {
        for (int j = 0; j < 3; j++) {
            float sum = 0.0f;
            for (int k = 0; k < 3; k++) sum = sum + p->m[i * 3 + k] * l->m[k * 3 + j];
            w->m[i * 3 + j] = sum;
        }
    }
    w->t.x = p->m[0] * l->t.x + p->m[1] * l->t.y + p->m[2] * l->t.z + p->t.x;
    w->t.y = p->m[3] * l->t.x + p->m[4] * l->t.y + p->m[5] * l->t.z + p->t.y;
    w->t.z = p->m[6] * l->t.x + p->m[7] * l->t.y + p->m[8] * l->t.z + p->t.z;
}

typedef struct Node {
    int32_t id;
    Transform local, world;
    struct Node **kids;
    size_t kid_count, kid_room;
} Node;

static long long node_count = 0;

// A node takes its id before its children are built.
static Node *build(int depth, uint64_t seed) {
    uint64_t r = xs_next(seed);
    Node *node = malloc(sizeof *node);
    *node = (Node){.id = (int32_t)node_count++, .local = local(r), .world = IDENTITY};
    if (depth == 0) return node;
    uint64_t kids = 1 + (r >> 40) % MAX_KIDS;
    for (uint64_t i = 0; i < kids; i++) {
        if (node->kid_count == node->kid_room) {
            node->kid_room = node->kid_room ? node->kid_room * 2 : 1;
            node->kids = realloc(node->kids, node->kid_room * sizeof *node->kids);
        }
        node->kids[node->kid_count++] = build(depth - 1, xs_next(r + i));
    }
    return node;
}

// Move the nodes whose turn it is.
static void animate(Node *node, int phase, float step) {
    if (node->id % 7 == phase) {
        node->local.t.x = step;
        node->local.t.z = 8.0f - step;
    }
    for (size_t k = 0; k < node->kid_count; k++) animate(node->kids[k], phase, step);
}

static void update(Node *node, const Transform *parent) {
    compose(parent, &node->local, &node->world);
    for (size_t k = 0; k < node->kid_count; k++) update(node->kids[k], &node->world);
}

static long long gather(const Node *node) {
    long long total = (long long)(node->world.t.x + node->world.t.y + node->world.t.z);
    for (size_t k = 0; k < node->kid_count; k++) total += gather(node->kids[k]);
    return total;
}

static void free_node(Node *node) {
    for (size_t k = 0; k < node->kid_count; k++) free_node(node->kids[k]);
    free(node->kids);
    free(node);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: scene DEPTH\n");
        return 2;
    }
    Node *root = build(atoi(argv[1]), 12345);
    long long total = 0;
    for (int frame = 0; frame < FRAMES; frame++) {
        animate(root, frame % 7, (float)(frame % 5));
        update(root, &IDENTITY);
        total += gather(root);
    }
    printf("%lld\n%lld\n", node_count, total);
    free_node(root);
    return 0;
}
