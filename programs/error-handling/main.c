// Errors that add up: price orders, and explain each that can't be.
#include <ctype.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef enum { OK, MALFORMED, NOT_A_NUMBER, OUT_OF_STOCK, UNKNOWN_ITEM } Kind;

// `about` is the word at fault, inside the order itself.
typedef struct {
    Kind kind;
    const char *about;
} Error;

static const Error ok = {OK, NULL};

static Error in_stock(const char *item, uint64_t *stock) {
    if (!strcmp(item, "apple")) *stock = 50;
    else if (!strcmp(item, "banana")) *stock = 80;
    else if (!strcmp(item, "cherry")) *stock = 100;
    else return (Error){UNKNOWN_ITEM, item};
    return ok;
}

static Error number(const char *text, uint64_t *number) {
    char *end;
    *number = strtoull(text, &end, 10);
    if (!isdigit((unsigned char)*text) || *end) return (Error){NOT_A_NUMBER, text};
    return ok;
}

// The order is cut into words where it lies.
static Error price(char *order, uint64_t *price) {
    char *words[3];
    size_t length = 0;
    order[strcspn(order, "\n")] = '\0';
    char *word;
    while ((word = strsep(&order, " "))) {
        if (length == 3) return (Error){MALFORMED, NULL};
        words[length++] = word;
    }
    if (length != 3) return (Error){MALFORMED, NULL};

    uint64_t stock, quantity, each;
    Error error;
    if ((error = in_stock(words[0], &stock)).kind) return error;
    if ((error = number(words[1], &quantity)).kind) return error;
    if ((error = number(words[2], &each)).kind) return error;
    if (quantity > stock) return (Error){OUT_OF_STOCK, words[0]};
    *price = quantity * each;
    return ok;
}

static void explain(Error error) {
    switch (error.kind) {
    case OK: break;
    case MALFORMED: printf("not an order\n"); break;
    case NOT_A_NUMBER: printf("%s is not a number\n", error.about); break;
    case OUT_OF_STOCK: printf("not enough of %s\n", error.about); break;
    case UNKNOWN_ITEM: printf("no such item as %s\n", error.about); break;
    }
}

int main(int argc, char **argv) {
    const char *path = argc > 1 ? argv[1] : "";
    FILE *file = fopen(path, "r");
    if (!file) {
        fprintf(stderr, "can't open %s\n", path);
        return 1;
    }
    uint64_t total = 0, priced;
    char *order = NULL;
    size_t capacity = 0;
    for (size_t at = 1; getline(&order, &capacity, file) != -1; at++) {
        Error error = price(order, &priced);
        if (error.kind) {
            printf("order %zu: ", at);
            explain(error);
        } else {
            total += priced;
        }
    }
    free(order);
    bool failed = ferror(file);
    fclose(file);
    if (failed) {
        fprintf(stderr, "can't read %s\n", path);
        return 1;
    }
    printf("total %" PRIu64 "\n", total);
    return 0;
}
