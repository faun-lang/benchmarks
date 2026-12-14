// Rbtree-ck: insert n keys into a persistent red-black tree, keeping every fifth
// version, then count the values that are true in the last.
// A C translation of Koka's test/bench/koka/rbtree-ck.kk (Apache-2.0), changed to
// take its size as an argument. Upstream's cpp/rbtree-ck.cpp copies a std::map at
// each checkpoint and is marked as not working; this follows the Koka instead:
// each insert copies the path it walks and shares the rest, and every node counts
// the trees holding it, so a version that is not kept is freed.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

enum Color { RED, BLACK };

typedef struct Tree {
    int64_t rc;
    enum Color color;
    struct Tree *left;
    int64_t key;
    bool value;
    struct Tree *right;
} Tree;

// The empty tree is NULL.

static Tree *share(Tree *t) {
    if (t) t->rc++;
    return t;
}

static void drop(Tree *t) {
    if (t && --t->rc == 0) {
        drop(t->left);
        drop(t->right);
        free(t);
    }
}

// A new node, which takes over the references `l` and `r`.
static Tree *node(enum Color c, Tree *l, int64_t k, bool v, Tree *r) {
    Tree *t = malloc(sizeof *t);
    *t = (Tree){.rc = 1, .color = c, .left = l, .key = k, .value = v, .right = r};
    return t;
}

static bool is_red(const Tree *t) { return t && t->color == RED; }

static int64_t count_true(const Tree *t, int64_t acc) {
    if (!t) return acc;
    acc = count_true(t->left, acc);
    if (t->value) acc++;
    return count_true(t->right, acc);
}

// `s` is the new left subtree of a black node `kv`, `vv` whose right is `t`.
// Both references are taken over.
static Tree *balance1(int64_t kv, bool vv, Tree *t, Tree *s) {
    Tree *res;
    if (!s) {
        drop(t);
        return NULL;
    } else if (is_red(s->left)) {
        Tree *l = s->left;
        res = node(RED, node(BLACK, share(l->left), l->key, l->value, share(l->right)), s->key,
                   s->value, node(BLACK, share(s->right), kv, vv, t));
    } else if (is_red(s->right)) {
        Tree *r = s->right;
        res = node(RED, node(BLACK, share(s->left), s->key, s->value, share(r->left)), r->key,
                   r->value, node(BLACK, share(r->right), kv, vv, t));
    } else {
        res = node(BLACK, node(RED, share(s->left), s->key, s->value, share(s->right)), kv, vv, t);
    }
    drop(s);
    return res;
}

// `s` is the new right subtree of a black node `kv`, `vv` whose left is `t`.
static Tree *balance2(Tree *t, int64_t kv, bool vv, Tree *s) {
    Tree *res;
    if (!s) {
        drop(t);
        return NULL;
    } else if (is_red(s->left)) {
        Tree *l = s->left;
        res = node(RED, node(BLACK, t, kv, vv, share(l->left)), l->key, l->value,
                   node(BLACK, share(l->right), s->key, s->value, share(s->right)));
    } else if (is_red(s->right)) {
        Tree *r = s->right;
        res = node(RED, node(BLACK, t, kv, vv, share(s->left)), s->key, s->value,
                   node(BLACK, share(r->left), r->key, r->value, share(r->right)));
    } else {
        res = node(BLACK, t, kv, vv, node(RED, share(s->left), s->key, s->value, share(s->right)));
    }
    drop(s);
    return res;
}

// A new tree with `kx` set to `vx`; `t` is left as it was.
static Tree *ins(Tree *t, int64_t kx, bool vx) {
    if (!t) return node(RED, NULL, kx, vx, NULL);
    Tree *l = t->left, *r = t->right;
    int64_t ky = t->key;
    bool vy = t->value;
    if (t->color == RED) {
        if (kx < ky) return node(RED, ins(l, kx, vx), ky, vy, share(r));
        if (kx == ky) return node(RED, share(l), kx, vx, share(r));
        return node(RED, share(l), ky, vy, ins(r, kx, vx));
    }
    if (kx < ky) {
        if (is_red(l)) return balance1(ky, vy, share(r), ins(l, kx, vx));
        return node(BLACK, ins(l, kx, vx), ky, vy, share(r));
    }
    if (kx == ky) return node(BLACK, share(l), kx, vx, share(r));
    if (is_red(r)) return balance2(share(l), ky, vy, ins(r, kx, vx));
    return node(BLACK, share(l), ky, vy, ins(r, kx, vx));
}

static Tree *insert(Tree *t, int64_t k, bool v) {
    Tree *u = ins(t, k, v);
    // `u` is new and held by no one else, so it can be blackened where it is.
    if (is_red(t)) u->color = BLACK;
    return u;
}

typedef struct List {
    Tree *head;
    struct List *tail;
} List;

static List *cons(Tree *t, List *rest) {
    List *l = malloc(sizeof *l);
    *l = (List){.head = t, .tail = rest};
    return l;
}

static List *make_trees(int64_t freq, int64_t n) {
    Tree *t = NULL;
    List *acc = NULL;
    for (; n > 0; n--) {
        Tree *u = insert(t, n, n % 10 == 0);
        drop(t);
        t = u;
        if (n % freq == 0) acc = cons(share(t), acc);
    }
    return cons(t, acc);
}

int main(int argc, char **argv) {
    char *end = "";
    if (argc < 2 || (strtol(argv[1], &end, 10), end == argv[1] || *end)) {
        fprintf(stderr, "usage: rbtree-ck N\n");
        return 2;
    }
    int64_t n = strtoll(argv[1], NULL, 10);
    List *trees = make_trees(5, n);
    printf("%lld\n", (long long)count_true(trees->head, 0));
    while (trees) {
        List *next = trees->tail;
        drop(trees->head);
        free(trees);
        trees = next;
    }
    return 0;
}
