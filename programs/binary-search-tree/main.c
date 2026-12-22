// Binary search tree: insert numbers into a tree, and print its size and height.
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct Tree {
    struct Tree *left, *right;
    uint64_t item;
} Tree;

static Tree *insert(Tree *tree, uint64_t item) {
    if (!tree) {
        tree = malloc(sizeof *tree);
        *tree = (Tree){.item = item};
    } else if (item < tree->item) {
        tree->left = insert(tree->left, item);
    } else if (item > tree->item) {
        tree->right = insert(tree->right, item);
    }
    return tree;
}

static size_t size(const Tree *tree) {
    return tree ? size(tree->left) + 1 + size(tree->right) : 0;
}

static size_t height(const Tree *tree) {
    if (!tree) return 0;
    size_t left = height(tree->left), right = height(tree->right);
    return 1 + (left > right ? left : right);
}

static void free_tree(Tree *tree) {
    if (!tree) return;
    free_tree(tree->left);
    free_tree(tree->right);
    free(tree);
}

int main(void) {
    Tree *tree = NULL;
    char *line = NULL;
    size_t capacity = 0;
    while (getline(&line, &capacity, stdin) != -1) tree = insert(tree, strtoull(line, NULL, 10));
    free(line);
    printf("size %zu\nheight %zu\n", size(tree), height(tree));
    free_tree(tree);
}
