// Perfect tree: build a perfect binary tree, and count its nodes.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// A leaf is a null pointer.
typedef struct Tree {
    struct Tree *left, *right;
} Tree;

static Tree *new_tree(unsigned depth) {
    if (depth == 0) return NULL;
    Tree *tree = malloc(sizeof *tree);
    *tree = (Tree){new_tree(depth - 1), new_tree(depth - 1)};
    return tree;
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
    Tree *tree = new_tree(depth);
    printf("Depth %u: %llu nodes\n", depth, (unsigned long long)len(tree));
    free_tree(tree);
    return 0;
}
