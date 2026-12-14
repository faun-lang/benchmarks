// Group by: one function that groups anything, used on purchases twice.
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef int Compare(const void *, const void *);

// Sort `items`, and call `visit` with each run of them that compare equal.
static void group_by(void *items, size_t length, size_t size, Compare *compare,
                     void (*visit)(const void *group, size_t length, void *context), void *context) {
    qsort(items, length, size, compare);
    char *start = items, *end = start + length * size;
    while (start < end) {
        char *next = start + size;
        while (next < end && compare(start, next) == 0) next += size;
        visit(start, (next - start) / size, context);
        start = next;
    }
}

typedef struct {
    char customer[16], item[16];
    uint64_t cents;
} Purchase;

static int by_customer(const void *a, const void *b) {
    return strcmp(((const Purchase *)a)->customer, ((const Purchase *)b)->customer);
}

static int by_length(const void *a, const void *b) {
    size_t left = strlen(((const Purchase *)a)->item), right = strlen(((const Purchase *)b)->item);
    return (left > right) - (left < right);
}

typedef struct {
    const char *customer;
    uint64_t cents;
} Spender;

// Keep the three who spent most. Customers come in order of name.
static void add_spender(const void *group, size_t length, void *context) {
    const Purchase *purchases = group;
    Spender *top = context, spender = {purchases->customer, 0};
    for (size_t i = 0; i < length; i++) spender.cents += purchases[i].cents;
    for (int i = 0; i < 3; i++) {
        if (!top[i].customer || spender.cents > top[i].cents) {
            Spender lower = top[i];
            top[i] = spender;
            spender = lower;
            if (!spender.customer) break;
        }
    }
}

static void print_length(const void *group, size_t length, void *context) {
    (void)context;
    printf("%zu items of %zu letters\n", length, strlen(((const Purchase *)group)->item));
}

int main(void) {
    size_t length = 0, capacity = 1024;
    Purchase *purchases = malloc(capacity * sizeof *purchases), *next = purchases;
    while (scanf("%15s %15s %" SCNu64, next->customer, next->item, &next->cents) == 3) {
        if (++length == capacity) purchases = realloc(purchases, (capacity *= 2) * sizeof *purchases);
        next = &purchases[length];
    }

    Spender top[3] = {0};
    group_by(purchases, length, sizeof *purchases, by_customer, add_spender, top);
    for (int i = 0; i < 3 && top[i].customer; i++)
        printf("%s spent %" PRIu64 "\n", top[i].customer, top[i].cents);
    group_by(purchases, length, sizeof *purchases, by_length, print_length, NULL);
    free(purchases);
    return 0;
}
