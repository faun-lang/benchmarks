// Scene: build a tree of nodes in one array, each naming its children by
// index, then for 16 frames move some and work out where every node is.
// A C translation of Goose's bench/cpp/scene.cpp (Apache-2.0), its arena
// and child indices row, changed to take its size as an argument.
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

typedef struct {
    int32_t id;
    Transform local, world;
    uint32_t kids[MAX_KIDS];
    uint8_t kid_count;
} Node;

static Node *pool;
static size_t pool_count, pool_room;

// A node is added before its children, so its index is its id. The pool
// may move as it grows, so a node is found again after each child.
static uint32_t build(int depth, uint64_t seed) {
    uint64_t r = xs_next(seed);
    uint32_t self = (uint32_t)pool_count;
    if (pool_count == pool_room) pool = realloc(pool, (pool_room = pool_room ? pool_room * 2 : 16) * sizeof *pool);
    pool[pool_count++] = (Node){.id = (int32_t)self, .local = local(r), .world = IDENTITY};
    if (depth == 0) return self;
    uint64_t kids = 1 + (r >> 40) % MAX_KIDS;
    for (uint64_t i = 0; i < kids; i++) {
        uint32_t kid = build(depth - 1, xs_next(r + i));
        Node *node = &pool[self];
        node->kids[node->kid_count++] = kid;
    }
    return self;
}

static void update(uint32_t at, const Transform *parent) {
    Node *node = &pool[at];
    compose(parent, &node->local, &node->world);
    for (int k = 0; k < node->kid_count; k++) update(node->kids[k], &node->world);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: scene DEPTH\n");
        return 2;
    }
    uint32_t root = build(atoi(argv[1]), 12345);
    long long total = 0;
    for (int frame = 0; frame < FRAMES; frame++) {
        // Move the nodes whose turn it is.
        float step = (float)(frame % 5);
        for (size_t i = 0; i < pool_count; i++) {
            if (pool[i].id % 7 == frame % 7) {
                pool[i].local.t.x = step;
                pool[i].local.t.z = 8.0f - step;
            }
        }
        update(root, &IDENTITY);
        for (size_t i = 0; i < pool_count; i++)
            total += (long long)(pool[i].world.t.x + pool[i].world.t.y + pool[i].world.t.z);
    }
    printf("%zu\n%lld\n", pool_count, total);
    free(pool);
    return 0;
}
