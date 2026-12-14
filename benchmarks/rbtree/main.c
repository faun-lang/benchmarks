// Rbtree: insert n keys into a red-black tree, then count the values that are true.
// Koka's test/fip/src/rbtree/rbtree-clrs.c (Apache-2.0), the tree of 'Introduction to
// Algorithms' changed in place, a malloc for each node, adapted to the driver of
// Koka's test/bench/koka/rbtree.kk: one tree of n keys, its size as an argument.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

enum Color { RED, BLACK };

typedef struct Node {
    int32_t key;
    bool value;
    enum Color color;
    struct Node *left;
    struct Node *right;
    struct Node *parent;
} Node;

typedef struct RedBlackTree {
    Node *nil;
    Node *root;
} RedBlackTree;

static void left_rotate(RedBlackTree *T, Node *x) {
    Node *y = x->right;
    x->right = y->left;
    if (y->left != T->nil) {
        y->left->parent = x;
    }
    y->parent = x->parent;
    if (x->parent == T->nil) {
        T->root = y;
    } else if (x == x->parent->left) {
        x->parent->left = y;
    } else {
        x->parent->right = y;
    }
    y->left = x;
    x->parent = y;
}

static void right_rotate(RedBlackTree *T, Node *x) {
    Node *y = x->left;
    x->left = y->right;
    if (y->right != T->nil) {
        y->right->parent = x;
    }
    y->parent = x->parent;
    if (x->parent == T->nil) {
        T->root = y;
    } else if (x == x->parent->right) {
        x->parent->right = y;
    } else {
        x->parent->left = y;
    }
    y->right = x;
    x->parent = y;
}

static void insert_fixup(RedBlackTree *T, Node *z) {
    while (z->parent->color == RED) {
        if (z->parent == z->parent->parent->left) {
            Node *y = z->parent->parent->right;
            if (y->color == RED) {
                z->parent->color = BLACK;
                y->color = BLACK;
                z->parent->parent->color = RED;
                z = z->parent->parent;
            } else {
                if (z == z->parent->right) {
                    z = z->parent;
                    left_rotate(T, z);
                }
                z->parent->color = BLACK;
                z->parent->parent->color = RED;
                right_rotate(T, z->parent->parent);
            }
        } else {
            Node *y = z->parent->parent->left;
            if (y->color == RED) {
                z->parent->color = BLACK;
                y->color = BLACK;
                z->parent->parent->color = RED;
                z = z->parent->parent;
            } else {
                if (z == z->parent->left) {
                    z = z->parent;
                    right_rotate(T, z);
                }
                z->parent->color = BLACK;
                z->parent->parent->color = RED;
                left_rotate(T, z->parent->parent);
            }
        }
    }
    T->root->color = BLACK;
}

static void insert(RedBlackTree *T, int32_t key, bool value) {
    Node *z = malloc(sizeof *z);
    z->key = key;
    z->value = value;
    Node *y = T->nil;
    Node *x = T->root;
    while (x != T->nil) {
        y = x;
        if (z->key < x->key) {
            x = x->left;
        } else {
            x = x->right;
        }
    }
    z->parent = y;
    if (y == T->nil) {
        T->root = z;
    } else if (z->key < y->key) {
        y->left = z;
    } else {
        y->right = z;
    }
    z->left = T->nil;
    z->right = T->nil;
    z->color = RED;
    insert_fixup(T, z);
}

static int32_t count_true(const Node *nil, const Node *t) {
    if (t == nil) return 0;
    return count_true(nil, t->left) + t->value + count_true(nil, t->right);
}

static void destroy(Node *nil, Node *t) {
    if (t == nil) return;
    destroy(nil, t->left);
    destroy(nil, t->right);
    free(t);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: rbtree N\n");
        return 2;
    }
    int32_t n = strtol(argv[1], NULL, 10);
    RedBlackTree t;
    t.nil = malloc(sizeof *t.nil);
    t.nil->color = BLACK;
    t.root = t.nil;
    for (int32_t i = n - 1; i >= 0; i--) {
        insert(&t, i, i % 10 == 0);
    }
    printf("%d\n", count_true(t.nil, t.root));
    destroy(t.nil, t.root);
    free(t.nil);
    return 0;
}
