// Invert tree: build a perfect binary tree, invert a copy of it twice, and
// check that it is the original again.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// A leaf is a null pointer.
typedef struct Tree {
    struct Tree *left, *right;
    uint64_t n;
} Tree;

static Tree *node(Tree *left, uint64_t n, Tree *right) {
    Tree *tree = malloc(sizeof *tree);
    *tree = (Tree){left, right, n};
    return tree;
}

// Its nodes numbered from n as a heap numbers them, so no two subtrees are equal.
static Tree *new_tree(unsigned depth, uint64_t n) {
    if (depth == 0) return NULL;
    return node(new_tree(depth - 1, 2 * n), n, new_tree(depth - 1, 2 * n + 1));
}

static Tree *copy(const Tree *tree) {
    return tree ? node(copy(tree->left), tree->n, copy(tree->right)) : NULL;
}

static void invert(Tree *tree) {
    if (!tree) return;
    Tree *left = tree->left;
    tree->left = tree->right;
    tree->right = left;
    invert(tree->left);
    invert(tree->right);
}

static bool equal(const Tree *a, const Tree *b) {
    if (!a || !b) return a == b;
    return a->n == b->n && equal(a->left, b->left) && equal(a->right, b->right);
}

// Every node, the leaves among them.
static uint64_t len(const Tree *tree) {
    return tree ? 1 + len(tree->left) + len(tree->right) : 1;
}

static void free_tree(Tree *tree) {
    if (!tree) return;
    free_tree(tree->left);
    free_tree(tree->right);
    free(tree);
}

int main(int argc, char **argv) {
    unsigned depth = argc > 1 ? (unsigned)atoi(argv[1]) : 10;
    Tree *tree = new_tree(depth, 1);
    Tree *back = copy(tree);
    invert(back);
    invert(back);
    printf("Depth %u: %llu nodes, inverted twice is the same: %s\n", depth,
           (unsigned long long)len(tree), equal(tree, back) ? "True" : "False");
    free_tree(back);
    free_tree(tree);
    return 0;
}
