// Tmap: copy a balanced tree of the numbers 1 to n with each number increased, a thousand times, and sum each copy.
// Koka's test/fip/src/tmap/tmap-std.c (Apache-2.0), changed to copy the tree a fixed thousand times, to sum in
// unsigned 32-bit numbers, which wrap where its int overflowed, and to exit 2 when given no size.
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

void tmap(struct node* root, uint32_t (*f)(uint32_t), struct node** dest) {
    while(root != NULL) {
        struct node* root_ = create_node(root->data);
        tmap(root->left, f, &root_->left);
        root_->data = f(root_->data);
        *dest = root_;
        dest = &root_->right;
        root = root->right;
    }
    *dest = NULL;
}

uint32_t increment(uint32_t x){
    return x+1;
}

void test(int n) {
    struct node* xs = insert_range(1, n);
    int iter = 1000;
    uint32_t x = 0;

    for(int i = 0; i < iter; i++) {
        struct node* ys;
        tmap(xs, increment, &ys);
        x += sum_tree(ys);
    }
    sum_tree(xs); // free xs

    printf("total: %u\n", x);
}

int main(int argc, char* argv[]) {
    int n;
    char *end = "";
    if (argc < 2 || (strtol(argv[1], &end, 10), end == argv[1] || *end)) {
        printf("Please provide a natural number as an argument.\n");
        return 2;
    } else {
        n = atoi(argv[1]);
    }

    test(n);

    return 0;
}
