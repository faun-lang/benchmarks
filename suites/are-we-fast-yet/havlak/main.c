// Havlak: finds the loops of a small control flow graph 1500 times, then those
// of a graph of 5213 blocks N + 1 times.
// A C translation of Are We Fast Yet's benchmarks/C++/src/havlak.h (Apache-2.0,
// Google's loop recognition benchmark as AWFY adapted it), changed to take as
// its size how many times the large graph's loops are found again, where AWFY
// fixes that at 50 and varies the small graph's 1500, and to print what it
// found. AWFY's Vector, Set and IdentityDictionary are written out for the
// types used here.
// Each search found again numbers its loops on from the last one's.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// AWFY's Vector: an array that grows at its end and is taken from its front.
typedef struct {
    void **storage;
    size_t capacity;
    size_t first;
    size_t last;
} Vector;

static void vector_init(Vector *v, size_t capacity) {
    *v = (Vector){capacity ? malloc(capacity * sizeof(void *)) : NULL, capacity, 0, 0};
}

static void vector_append(Vector *v, void *elem) {
    if (v->storage == NULL) {
        v->capacity = 10;
        v->storage = malloc(v->capacity * sizeof(void *));
    } else if (v->last >= v->capacity) {
        v->capacity *= 2;
        v->storage = realloc(v->storage, v->capacity * sizeof(void *));
    }
    v->storage[v->last++] = elem;
}

static size_t vector_size(const Vector *v) { return v->last - v->first; }
static bool vector_is_empty(const Vector *v) { return v->last == v->first; }
static void *vector_at(const Vector *v, size_t i) { return v->storage[v->first + i]; }

static void *vector_remove_first(Vector *v) {
    if (vector_is_empty(v)) return NULL;
    v->first += 1;
    return v->storage[v->first - 1];
}

// Sets the element at `i`, growing the vector to hold it.
static void vector_at_put(Vector *v, size_t i, void *val) {
    if (v->storage == NULL) {
        v->capacity = i + 1 > 10 ? i + 1 : 10;
        v->storage = calloc(v->capacity, sizeof(void *));
    } else if (i >= v->last - v->first) {
        size_t new_length = v->capacity;
        while (new_length <= i + v->first) new_length *= 2;
        void **storage = calloc(new_length, sizeof(void *));
        for (size_t k = 0; k < v->last; k++) storage[k] = v->storage[k];
        free(v->storage);
        v->storage = storage;
        v->capacity = new_length;
    }
    v->storage[v->first + i] = val;
    if (v->last < i + 1) v->last = i + 1;
}

static bool vector_has(const Vector *v, const void *e) {
    for (size_t i = v->first; i < v->last; i++) {
        if (v->storage[i] == e) return true;
    }
    return false;
}

static void vector_destroy(Vector *v) { free(v->storage); }

// AWFY's Set of numbers: a vector searched before each addition.
typedef struct {
    int32_t *items;
    size_t size;
    size_t capacity;
} IntSet;

static void int_set_add(IntSet *s, int32_t n) {
    for (size_t i = 0; i < s->size; i++) {
        if (s->items[i] == n) return;
    }
    if (s->size == s->capacity) {
        s->capacity = s->capacity ? s->capacity * 2 : 10;
        s->items = realloc(s->items, s->capacity * sizeof(int32_t));
    }
    s->items[s->size++] = n;
}

typedef struct {
    int32_t *items;
    size_t size;
    size_t capacity;
} IntVector;

static void int_vector_append(IntVector *v, int32_t n) {
    if (v->size == v->capacity) {
        v->capacity = v->capacity ? v->capacity * 2 : 10;
        v->items = realloc(v->items, v->capacity * sizeof(int32_t));
    }
    v->items[v->size++] = n;
}

typedef struct BasicBlock {
    Vector in_edges;
    Vector out_edges;
    int32_t name;
} BasicBlock;

// AWFY's IdentityDictionary from blocks to numbers: chained buckets, hashed
// by the block's name, that double when they hold more entries than buckets.
typedef struct Entry {
    uint32_t hash;
    const BasicBlock *key;
    int32_t value;
    struct Entry *next;
} Entry;

typedef struct {
    Entry **buckets;
    uint32_t size;
    uint32_t capacity;
} Dictionary;

static void dictionary_init(Dictionary *d) {
    d->capacity = 16;
    d->size = 0;
    d->buckets = calloc(d->capacity, sizeof(Entry *));
}

static uint32_t dictionary_hash(const BasicBlock *key) {
    uint32_t h = (uint32_t)key->name;
    return h ^ (h >> 16);
}

static int32_t *dictionary_at(const Dictionary *d, const BasicBlock *key) {
    uint32_t h = dictionary_hash(key);
    for (Entry *e = d->buckets[h & (d->capacity - 1)]; e != NULL; e = e->next) {
        if (e->hash == h && e->key == key) return &e->value;
    }
    return NULL;
}

static void dictionary_resize(Dictionary *d) {
    uint32_t old_capacity = d->capacity;
    Entry **old = d->buckets;
    d->capacity *= 2;
    d->buckets = calloc(d->capacity, sizeof(Entry *));
    for (uint32_t i = 0; i < old_capacity; i++) {
        Entry *lo_head = NULL, *lo_tail = NULL, *hi_head = NULL, *hi_tail = NULL;
        for (Entry *e = old[i]; e != NULL; e = e->next) {
            if ((e->hash & old_capacity) == 0) {
                if (lo_tail == NULL) lo_head = e; else lo_tail->next = e;
                lo_tail = e;
            } else {
                if (hi_tail == NULL) hi_head = e; else hi_tail->next = e;
                hi_tail = e;
            }
        }
        if (lo_tail != NULL) {
            lo_tail->next = NULL;
            d->buckets[i] = lo_head;
        }
        if (hi_tail != NULL) {
            hi_tail->next = NULL;
            d->buckets[i + old_capacity] = hi_head;
        }
    }
    free(old);
}

static void dictionary_at_put(Dictionary *d, const BasicBlock *key, int32_t value) {
    uint32_t h = dictionary_hash(key);
    Entry **slot = &d->buckets[h & (d->capacity - 1)];
    while (*slot != NULL) {
        if ((*slot)->hash == h && (*slot)->key == key) {
            (*slot)->value = value;
            return;
        }
        slot = &(*slot)->next;
    }
    Entry *e = malloc(sizeof *e);
    *e = (Entry){h, key, value, NULL};
    *slot = e;
    d->size += 1;
    if (d->size > d->capacity) dictionary_resize(d);
}

static void dictionary_destroy(Dictionary *d) {
    for (uint32_t i = 0; i < d->capacity; i++) {
        Entry *e = d->buckets[i];
        while (e != NULL) {
            Entry *next = e->next;
            free(e);
            e = next;
        }
    }
    free(d->buckets);
}

typedef struct {
    Vector basic_block_map;
    BasicBlock *start_node;
    int32_t edge_count;
} ControlFlowGraph;

static BasicBlock *create_node(ControlFlowGraph *cfg, int32_t name) {
    BasicBlock *node;
    if ((size_t)name < vector_size(&cfg->basic_block_map) && vector_at(&cfg->basic_block_map, name) != NULL) {
        node = vector_at(&cfg->basic_block_map, name);
    } else {
        node = malloc(sizeof *node);
        vector_init(&node->in_edges, 2);
        vector_init(&node->out_edges, 2);
        node->name = name;
        vector_at_put(&cfg->basic_block_map, name, node);
    }
    if (vector_size(&cfg->basic_block_map) == 1) cfg->start_node = node;
    return node;
}

static void add_edge(ControlFlowGraph *cfg, int32_t from_name, int32_t to_name) {
    BasicBlock *from = create_node(cfg, from_name);
    BasicBlock *to = create_node(cfg, to_name);
    vector_append(&from->out_edges, to);
    vector_append(&to->in_edges, from);
    cfg->edge_count += 1;
}

typedef struct SimpleLoop {
    Vector basic_blocks;
    Vector children;
    struct SimpleLoop *parent;
    BasicBlock *header;
    bool is_reducible;
    bool is_root;
    int32_t nesting_level;
    int32_t counter;
    int32_t depth_level;
} SimpleLoop;

static SimpleLoop *simple_loop_new(BasicBlock *bb, bool is_reducible) {
    SimpleLoop *loop = calloc(1, sizeof *loop);
    vector_init(&loop->basic_blocks, 10);
    vector_init(&loop->children, 10);
    loop->header = bb;
    loop->is_reducible = is_reducible;
    if (bb != NULL) vector_append(&loop->basic_blocks, bb);
    return loop;
}

static void set_add(Vector *set, void *e) {
    if (!vector_has(set, e)) vector_append(set, e);
}

static void set_parent(SimpleLoop *loop, SimpleLoop *parent) {
    loop->parent = parent;
    set_add(&parent->children, loop);
}

static void set_nesting_level(SimpleLoop *loop, int32_t level) {
    loop->nesting_level = level;
    if (level == 0) loop->is_root = true;
}

typedef struct {
    SimpleLoop *root;
    Vector loops;
    int32_t loop_counter;
} LoopStructureGraph;

// The loops are numbered from loop_counter on.
static void lsg_init(LoopStructureGraph *lsg, int32_t loop_counter) {
    lsg->root = simple_loop_new(NULL, true);
    vector_init(&lsg->loops, 0);
    lsg->loop_counter = loop_counter;
    set_nesting_level(lsg->root, 0);
    lsg->root->counter = lsg->loop_counter++;
    vector_append(&lsg->loops, lsg->root);
}

static SimpleLoop *create_new_loop(LoopStructureGraph *lsg, BasicBlock *bb, bool is_reducible) {
    SimpleLoop *loop = simple_loop_new(bb, is_reducible);
    loop->counter = lsg->loop_counter++;
    vector_append(&lsg->loops, loop);
    return loop;
}

static void calculate_nesting_level_rec(SimpleLoop *loop, int32_t depth) {
    loop->depth_level = depth;
    for (size_t i = 0; i < vector_size(&loop->children); i++) {
        SimpleLoop *child = vector_at(&loop->children, i);
        calculate_nesting_level_rec(child, depth + 1);
        int32_t level = 1 + child->nesting_level;
        set_nesting_level(loop, loop->nesting_level > level ? loop->nesting_level : level);
    }
}

static void calculate_nesting_level(LoopStructureGraph *lsg) {
    for (size_t i = 0; i < vector_size(&lsg->loops); i++) {
        SimpleLoop *loop = vector_at(&lsg->loops, i);
        if (!loop->is_root && loop->parent == NULL) set_parent(loop, lsg->root);
    }
    calculate_nesting_level_rec(lsg->root, 0);
}

static void lsg_destroy(LoopStructureGraph *lsg) {
    for (size_t i = 0; i < vector_size(&lsg->loops); i++) {
        SimpleLoop *loop = vector_at(&lsg->loops, i);
        vector_destroy(&loop->basic_blocks);
        vector_destroy(&loop->children);
        free(loop);
    }
    vector_destroy(&lsg->loops);
}

typedef struct UnionFindNode {
    struct UnionFindNode *parent;
    BasicBlock *bb;
    SimpleLoop *loop;
    int32_t dfs_number;
} UnionFindNode;

static void init_node(UnionFindNode *node, BasicBlock *bb, int32_t dfs_number) {
    node->parent = node;
    node->bb = bb;
    node->dfs_number = dfs_number;
    node->loop = NULL;
}

// The node's set, with every node passed on the way made to point at it.
static UnionFindNode *find_set(UnionFindNode *start) {
    Vector node_list;
    vector_init(&node_list, 0);
    UnionFindNode *node = start;
    while (node != node->parent) {
        if (node->parent != node->parent->parent) vector_append(&node_list, node);
        node = node->parent;
    }
    for (size_t i = 0; i < vector_size(&node_list); i++) {
        UnionFindNode *iter = vector_at(&node_list, i);
        iter->parent = start->parent;
    }
    vector_destroy(&node_list);
    return node;
}

enum { BB_TOP, BB_NONHEADER, BB_REDUCIBLE, BB_SELF, BB_IRREDUCIBLE, BB_DEAD, BB_LAST };
enum { UNVISITED = INT32_MAX, MAXNONBACKPREDS = 32 * 1024 };

typedef struct {
    ControlFlowGraph *cfg;
    LoopStructureGraph *lsg;
    IntSet *non_back_preds;
    IntVector *back_preds;
    Dictionary number;
    int32_t size;
    int32_t *header;
    int32_t *type;
    int32_t *last;
    UnionFindNode **nodes;
} HavlakLoopFinder;

static bool is_ancestor(const HavlakLoopFinder *f, int32_t w, int32_t v) {
    return w <= v && v <= f->last[w];
}

static int32_t do_dfs(HavlakLoopFinder *f, BasicBlock *current_node, int32_t current) {
    init_node(f->nodes[current], current_node, current);
    dictionary_at_put(&f->number, current_node, current);
    int32_t last_id = current;
    Vector *outer_blocks = &current_node->out_edges;
    for (size_t i = 0; i < vector_size(outer_blocks); i++) {
        BasicBlock *target = vector_at(outer_blocks, i);
        if (*dictionary_at(&f->number, target) == UNVISITED) last_id = do_dfs(f, target, last_id + 1);
    }
    f->last[current] = last_id;
    return last_id;
}

static void init_all_nodes(HavlakLoopFinder *f) {
    Vector *blocks = &f->cfg->basic_block_map;
    for (size_t i = 0; i < vector_size(blocks); i++) dictionary_at_put(&f->number, vector_at(blocks, i), UNVISITED);
    do_dfs(f, f->cfg->start_node, 0);
}

static void process_edges(HavlakLoopFinder *f, BasicBlock *node_w, int32_t w) {
    for (size_t i = 0; i < vector_size(&node_w->in_edges); i++) {
        BasicBlock *node_v = vector_at(&node_w->in_edges, i);
        int32_t v = *dictionary_at(&f->number, node_v);
        if (v != UNVISITED) {
            if (is_ancestor(f, w, v)) {
                int_vector_append(&f->back_preds[w], v);
            } else {
                int_set_add(&f->non_back_preds[w], v);
            }
        }
    }
}

static void identify_edges(HavlakLoopFinder *f, int32_t size) {
    for (int32_t w = 0; w < size; w++) {
        f->header[w] = 0;
        f->type[w] = BB_NONHEADER;
        BasicBlock *node_w = f->nodes[w]->bb;
        if (node_w == NULL) {
            f->type[w] = BB_DEAD;
        } else {
            process_edges(f, node_w, w);
        }
    }
}

static void step_d(HavlakLoopFinder *f, int32_t w, Vector *node_pool) {
    IntVector *preds = &f->back_preds[w];
    for (size_t i = 0; i < preds->size; i++) {
        int32_t v = preds->items[i];
        if (v != w) {
            vector_append(node_pool, find_set(f->nodes[v]));
        } else {
            f->type[w] = BB_SELF;
        }
    }
}

static void step_e_process_non_back_preds(HavlakLoopFinder *f, int32_t w, Vector *node_pool, Vector *work_list,
                                          UnionFindNode *x) {
    IntSet *preds = &f->non_back_preds[x->dfs_number];
    for (size_t i = 0; i < preds->size; i++) {
        UnionFindNode *y = f->nodes[preds->items[i]];
        UnionFindNode *ydash = find_set(y);
        if (!is_ancestor(f, w, ydash->dfs_number)) {
            f->type[w] = BB_IRREDUCIBLE;
            int_set_add(&f->non_back_preds[w], ydash->dfs_number);
        } else if (ydash->dfs_number != w && !vector_has(node_pool, ydash)) {
            vector_append(work_list, ydash);
            vector_append(node_pool, ydash);
        }
    }
}

static void set_loop_attributes(HavlakLoopFinder *f, int32_t w, Vector *node_pool, SimpleLoop *loop) {
    f->nodes[w]->loop = loop;
    for (size_t i = 0; i < vector_size(node_pool); i++) {
        UnionFindNode *node = vector_at(node_pool, i);
        f->header[node->dfs_number] = w;
        node->parent = f->nodes[w];
        if (node->loop != NULL) {
            set_parent(node->loop, loop);
        } else {
            set_add(&loop->basic_blocks, node->bb);
        }
    }
}

static void find_loops(ControlFlowGraph *cfg, LoopStructureGraph *lsg) {
    if (cfg->start_node == NULL) return;
    int32_t size = (int32_t)vector_size(&cfg->basic_block_map);
    HavlakLoopFinder f = {
        .cfg = cfg,
        .lsg = lsg,
        .non_back_preds = calloc(size, sizeof(IntSet)),
        .back_preds = calloc(size, sizeof(IntVector)),
        .size = size,
        .header = malloc(size * sizeof(int32_t)),
        .type = malloc(size * sizeof(int32_t)),
        .last = malloc(size * sizeof(int32_t)),
        .nodes = malloc(size * sizeof(UnionFindNode *)),
    };
    dictionary_init(&f.number);
    for (int32_t i = 0; i < size; i++) f.nodes[i] = calloc(1, sizeof(UnionFindNode));

    init_all_nodes(&f);
    identify_edges(&f, size);

    // The start node is the root of every other loop.
    f.header[0] = 0;
    for (int32_t w = size - 1; w >= 0; w--) {
        Vector node_pool;  // 'P' in Havlak's paper
        vector_init(&node_pool, 0);
        BasicBlock *node_w = f.nodes[w]->bb;
        if (node_w != NULL) {
            step_d(&f, w, &node_pool);
            Vector work_list;
            vector_init(&work_list, 0);
            for (size_t i = 0; i < vector_size(&node_pool); i++) vector_append(&work_list, vector_at(&node_pool, i));
            if (vector_size(&node_pool) != 0) f.type[w] = BB_REDUCIBLE;

            bool gave_up = false;
            while (!vector_is_empty(&work_list)) {
                UnionFindNode *x = vector_remove_first(&work_list);
                if (f.non_back_preds[x->dfs_number].size > MAXNONBACKPREDS) {
                    gave_up = true;
                    break;
                }
                step_e_process_non_back_preds(&f, w, &node_pool, &work_list, x);
            }
            vector_destroy(&work_list);
            if (gave_up) {
                vector_destroy(&node_pool);
                break;
            }
            if (vector_size(&node_pool) > 0 || f.type[w] == BB_SELF) {
                SimpleLoop *loop = create_new_loop(lsg, node_w, f.type[w] != BB_IRREDUCIBLE);
                set_loop_attributes(&f, w, &node_pool, loop);
            }
        }
        vector_destroy(&node_pool);
    }

    for (int32_t i = 0; i < size; i++) {
        free(f.non_back_preds[i].items);
        free(f.back_preds[i].items);
        free(f.nodes[i]);
    }
    free(f.non_back_preds);
    free(f.back_preds);
    free(f.header);
    free(f.type);
    free(f.last);
    free(f.nodes);
    dictionary_destroy(&f.number);
}

static int32_t build_diamond(ControlFlowGraph *cfg, int32_t start) {
    int32_t bb0 = start;
    add_edge(cfg, bb0, bb0 + 1);
    add_edge(cfg, bb0, bb0 + 2);
    add_edge(cfg, bb0 + 1, bb0 + 3);
    add_edge(cfg, bb0 + 2, bb0 + 3);
    return bb0 + 3;
}

static void build_connect(ControlFlowGraph *cfg, int32_t start, int32_t end) { add_edge(cfg, start, end); }

static int32_t build_straight(ControlFlowGraph *cfg, int32_t start, int32_t n) {
    for (int32_t i = 0; i < n; i++) build_connect(cfg, start + i, start + i + 1);
    return start + n;
}

static int32_t build_base_loop(ControlFlowGraph *cfg, int32_t from) {
    int32_t header = build_straight(cfg, from, 1);
    int32_t diamond1 = build_diamond(cfg, header);
    int32_t d11 = build_straight(cfg, diamond1, 1);
    int32_t diamond2 = build_diamond(cfg, d11);
    int32_t footer = build_straight(cfg, diamond2, 1);
    build_connect(cfg, diamond2, d11);
    build_connect(cfg, diamond1, header);
    build_connect(cfg, footer, from);
    footer = build_straight(cfg, footer, 1);
    return footer;
}

static void construct_simple_cfg(ControlFlowGraph *cfg) {
    create_node(cfg, 0);
    build_base_loop(cfg, 0);
    create_node(cfg, 1);
    add_edge(cfg, 0, 2);
}

static void construct_cfg(ControlFlowGraph *cfg, int32_t par_loops, int32_t ppar_loops, int32_t pppar_loops) {
    int32_t n = 2;
    for (int32_t parlooptrees = 0; parlooptrees < par_loops; parlooptrees++) {
        create_node(cfg, n + 1);
        build_connect(cfg, 2, n + 1);
        n += 1;
        for (int32_t i = 0; i < ppar_loops; i++) {
            int32_t top = n;
            n = build_straight(cfg, n, 1);
            for (int32_t j = 0; j < pppar_loops; j++) n = build_base_loop(cfg, n);
            int32_t bottom = build_straight(cfg, n, 1);
            build_connect(cfg, n, top);
            n = bottom;
        }
        build_connect(cfg, n, 1);
    }
}

int main(int argc, char **argv) {
    char *end;
    long find_loop_iterations = argc > 1 ? strtol(argv[1], &end, 10) : 0;
    if (find_loop_iterations <= 0 || find_loop_iterations > INT32_MAX || *end != '\0') {
        fprintf(stderr, "usage: havlak FIND-LOOP-ITERATIONS\n");
        return 2;
    }
    int32_t dummy_loops = 1500;

    ControlFlowGraph cfg = {0};
    vector_init(&cfg.basic_block_map, 0);
    LoopStructureGraph lsg;
    lsg_init(&lsg, 0);
    create_node(&cfg, 0);

    construct_simple_cfg(&cfg);
    for (int32_t i = 0; i < dummy_loops; i++) find_loops(&cfg, &lsg);
    construct_cfg(&cfg, 10, 10, 5);
    find_loops(&cfg, &lsg);
    int32_t found = 0;
    for (int32_t i = 0; i < find_loop_iterations; i++) {
        LoopStructureGraph l;
        lsg_init(&l, found);
        find_loops(&cfg, &l);
        found = l.loop_counter;
        lsg_destroy(&l);
    }
    calculate_nesting_level(&lsg);

    int32_t loops = (int32_t)vector_size(&lsg.loops);
    int32_t nodes = (int32_t)vector_size(&cfg.basic_block_map);
    bool verified = loops == 6102 && nodes == 5213;
    printf("%s\n", verified ? "verified" : "wrong");
    printf("loops: %d\n", loops);
    printf("blocks: %d\n", nodes);
    printf("deepest nesting: %d\n", lsg.root->nesting_level);
    printf("loops found again: %d\n", found);

    for (size_t i = 0; i < vector_size(&cfg.basic_block_map); i++) {
        BasicBlock *bb = vector_at(&cfg.basic_block_map, i);
        vector_destroy(&bb->in_edges);
        vector_destroy(&bb->out_edges);
        free(bb);
    }
    vector_destroy(&cfg.basic_block_map);
    lsg_destroy(&lsg);
    return 0;
}
