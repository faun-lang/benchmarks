// Tmap: copy a balanced tree of the numbers 1 to n a thousand times, round i adding i to each number, and sum each copy.
// Koka's test/fip/src/tmap/tmap-std.c (Apache-2.0), changed to copy the tree a fixed thousand times, round i
// adding i where it adds 1, to sum in unsigned 32-bit numbers, which wrap where its int overflowed, and to exit 2
// when given no size.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

struct node {
    uint32_t data;
    struct node* left;
    struct node* right;
};

struct node* create_node(uint32_t data) {
    struct node* new_node = (struct node*)malloc(sizeof(struct node));
    new_node->data = data;
    new_node->left = NULL;
    new_node->right = NULL;
    return new_node;
}

struct node* insert_range(int32_t start, int32_t end) {
    if (start > end) return NULL;

    int32_t mid = start + (end - start) / 2;
    struct node* root = create_node(mid);

    root->left = insert_range(start, mid - 1);
    root->right = insert_range(mid + 1, end);

    return root;
}

uint32_t sum_tree(struct node* root) {
    if (root == NULL) return 0;

    uint32_t n = root->data + sum_tree(root->left) + sum_tree(root->right);
    free(root);
    return n;
}

void tmap(struct node* root, uint32_t k, struct node** dest) {
    while(root != NULL) {
        struct node* root_ = create_node(root->data);
        tmap(root->left, k, &root_->left);
        root_->data = root_->data + k;
        *dest = root_;
        dest = &root_->right;
        root = root->right;
    }
    *dest = NULL;
}

void test(int n) {
    struct node* xs = insert_range(1, n);
    int iter = 1000;
    uint32_t x = 0;

    for(int i = 1; i <= iter; i++) {
        struct node* ys;
        tmap(xs, i, &ys);
        x += sum_tree(ys);
    }
    sum_tree(xs); // free xs

    printf("total: %u\n", x);
}

int main(int argc, char* argv[]) {
    int n;
    if (argc < 2) {
        printf("Please provide a natural number as an argument.\n");
        return 2;
    } else {
        n = atoi(argv[1]);
    }

    test(n);

    return 0;
}
