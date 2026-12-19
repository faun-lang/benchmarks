// Binary trees: build perfect binary trees and count their nodes, each node allocated on its own.
#include <stdio.h>
#include <stdlib.h>

typedef struct Node {
    struct Node *left, *right;
} Node;

static Node *tree(int depth) {
    Node *node = malloc(sizeof *node);
    node->left = depth > 0 ? tree(depth - 1) : NULL;
    node->right = depth > 0 ? tree(depth - 1) : NULL;
    return node;
}

static long count(Node *node) {
    return node->left ? 1 + count(node->left) + count(node->right) : 1;
}

static void delete(Node *node) {
    if (node->left) {
        delete(node->left);
        delete(node->right);
    }
    free(node);
}

int main(int argc, char **argv) {
    int min_depth = 4;
    int max_depth = argc > 1 ? atoi(argv[1]) : 10;
    if (max_depth < min_depth + 2) max_depth = min_depth + 2;

    Node *stretch = tree(max_depth + 1);
    printf("stretch tree of depth %d\t check: %ld\n", max_depth + 1, count(stretch));
    delete(stretch);

    Node *long_lived = tree(max_depth);
    for (int depth = min_depth; depth <= max_depth; depth += 2) {
        long trees = 1L << (max_depth - depth + min_depth);
        long nodes = 0;
        for (long i = 0; i < trees; i++) {
            Node *node = tree(depth);
            nodes += count(node);
            delete(node);
        }
        printf("%ld\t trees of depth %d\t check: %ld\n", trees, depth, nodes);
    }
    printf("long lived tree of depth %d\t check: %ld\n", max_depth, count(long_lived));
    delete(long_lived);
}
