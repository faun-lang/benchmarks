// Scene: build a tree of nodes that each own a list of their children,
// then for 16 frames move some and work out where every node is.
// Goose's bench/cpp/scene.cpp, VARIANT 0, in C (Apache-2.0): see the suite's README for what differs.
// A scene graph: see bench/goose/scene.goose. A tree with 1..4 children per
// node, whose world transforms are recomposed from the parent's every frame
// after some of the nodes move. Every transform is an axis-aligned 90-degree
// rotation with an integer translation, so all the f32 math is exact and the
// checksum is bit-identical everywhere.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static inline uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static inline uint64_t xs_mod(uint64_t x, uint64_t k) { return x % k; }

// Matches goose's print(i64): decimal, one per line.
static inline void emit(long long v) { printf("%lld\n", v); }

static const long long FRAMES = 16;
static const int MAXKIDS = 4;

typedef struct { float x, y, z; } F3;
typedef struct { float m[9]; F3 t; } Xf;

static const Xf IDENT = { { 1.0f, 0.0f, 0.0f, 0.0f, 1.0f, 0.0f, 0.0f, 0.0f, 1.0f }, { 0.0f, 0.0f, 0.0f } };

// One of twelve axis-aligned rotations, from the seed.
static void rotation(uint64_t seed, float *m) {
    long long axis = (long long)xs_mod(seed, 3);
    long long quarter = (long long)xs_mod(seed >> 8, 4);
    float c = 1.0f, s = 0.0f;
    if (quarter == 1) { c = 0.0f; s = 1.0f; }
    else if (quarter == 2) { c = -1.0f; s = 0.0f; }
    else if (quarter == 3) { c = 0.0f; s = -1.0f; }
    if (axis == 0) {
        m[0] = 1.0f; m[1] = 0.0f; m[2] = 0.0f;
        m[3] = 0.0f; m[4] = c;    m[5] = -s;
        m[6] = 0.0f; m[7] = s;    m[8] = c;
    } else if (axis == 1) {
        m[0] = c;    m[1] = 0.0f; m[2] = s;
        m[3] = 0.0f; m[4] = 1.0f; m[5] = 0.0f;
        m[6] = -s;   m[7] = 0.0f; m[8] = c;
    } else {
        m[0] = c;    m[1] = -s;   m[2] = 0.0f;
        m[3] = s;    m[4] = c;    m[5] = 0.0f;
        m[6] = 0.0f; m[7] = 0.0f; m[8] = 1.0f;
    }
}

// world = parent o local: a 3x3 product and a transformed translation.
static void compose(const Xf *p, const Xf *l, Xf *w) {
    for (int i = 0; i < 3; i++) {
        for (int j = 0; j < 3; j++) {
            float s = 0.0f;
            for (int k = 0; k < 3; k++) s = s + p->m[i * 3 + k] * l->m[k * 3 + j];
            w->m[i * 3 + j] = s;
        }
    }
    w->t.x = p->m[0] * l->t.x + p->m[1] * l->t.y + p->m[2] * l->t.z + p->t.x;
    w->t.y = p->m[3] * l->t.x + p->m[4] * l->t.y + p->m[5] * l->t.z + p->t.y;
    w->t.z = p->m[6] * l->t.x + p->m[7] * l->t.y + p->m[8] * l->t.z + p->t.z;
}

typedef struct Node {
    int32_t id;
    Xf local, world;
    struct Node **kids;
    size_t kids_size, kids_cap;
} Node;

static long long node_count = 0;

// The node takes its id before its children are built, so ids are the
// pre-order creation order the Goose pool has.
static Node *build(long long depth, uint64_t seed) {
    uint64_t r = xs_next(seed);
    Node *nd = calloc(1, sizeof *nd);
    nd->id = (int32_t)node_count++;
    rotation(r, nd->local.m);
    nd->local.t = (F3) { (float)xs_mod(r >> 16, 9), (float)xs_mod(r >> 24, 9), (float)xs_mod(r >> 32, 9) };
    nd->world = IDENT;
    if (depth == 0) return nd;
    long long n = 1 + (long long)xs_mod(r >> 40, MAXKIDS);
    for (long long i = 0; i < n; i++) {
        Node *k = build(depth - 1, xs_next(r + (uint64_t)i));
        if (nd->kids_size == nd->kids_cap) {
            nd->kids_cap = nd->kids_cap ? nd->kids_cap * 2 : 1;
            nd->kids = realloc(nd->kids, nd->kids_cap * sizeof *nd->kids);
        }
        nd->kids[nd->kids_size++] = k;
    }
    return nd;
}

static void free_node(Node *n) {
    for (size_t k = 0; k < n->kids_size; k++) free_node(n->kids[k]);
    free(n->kids);
    free(n);
}

static void animate(Node *n, long long phase, float step) {
    if (n->id % 7 == phase) { n->local.t.x = step; n->local.t.z = 8.0f - step; }
    for (size_t k = 0; k < n->kids_size; k++) animate(n->kids[k], phase, step);
}

static void update(Node *n, const Xf *parent) {
    compose(parent, &n->local, &n->world);
    for (size_t k = 0; k < n->kids_size; k++) update(n->kids[k], &n->world);
}

static long long gather(const Node *n) {
    long long t = (long long)(n->world.t.x + n->world.t.y + n->world.t.z);
    for (size_t k = 0; k < n->kids_size; k++) t += gather(n->kids[k]);
    return t;
}

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: scene SIZE\n");
        return 2;
    }
    Node *root = build(n, 12345);
    long long total = 0;
    for (long long f = 0; f < FRAMES; f++) {
        // A seventh of the nodes move each frame: the animation.
        animate(root, f % 7, (float)(f % 5));
        update(root, &IDENT);
        // Where everything ended up, as an integer: exact in f32, summed in i64.
        total += gather(root);
    }
    emit(node_count);
    emit(total);
    free_node(root);
    return 0;
}
