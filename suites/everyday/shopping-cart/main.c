// Shopping cart: change a cart, save it, and go back to what was saved.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    char name[24];
    unsigned long quantity;
} Item;

typedef struct {
    Item *items;
    size_t length;
} Cart;

static void add(Cart *cart, const char *name, unsigned long quantity) {
    for (size_t i = 0; i < cart->length; i++) {
        if (!strcmp(cart->items[i].name, name)) {
            cart->items[i].quantity += quantity;
            return;
        }
    }
    cart->items = realloc(cart->items, (cart->length + 1) * sizeof *cart->items);
    Item *item = &cart->items[cart->length++];
    snprintf(item->name, sizeof item->name, "%s", name);
    item->quantity = quantity;
}

static void remove_item(Cart *cart, const char *name) {
    size_t kept = 0;
    for (size_t i = 0; i < cart->length; i++)
        if (strcmp(cart->items[i].name, name)) cart->items[kept++] = cart->items[i];
    cart->length = kept;
}

static Cart copy(const Cart *cart) {
    Cart copied = {malloc(cart->length * sizeof *cart->items + 1), cart->length};
    if (cart->length) memcpy(copied.items, cart->items, cart->length * sizeof *cart->items);
    return copied;
}

static void print_cart(const char *label, const Cart *cart) {
    printf("%s: ", label);
    if (cart->length == 0) printf("nothing");
    for (size_t i = 0; i < cart->length; i++)
        printf("%s%s %lu", i ? ", " : "", cart->items[i].name, cart->items[i].quantity);
    printf("\n");
}

int main(void) {
    Cart cart = {0}, empty = {0}, *saved = NULL;
    size_t length = 0, room = 0, capacity = 0;
    char *line = NULL, name[24];
    unsigned long quantity;
    while (getline(&line, &capacity, stdin) != -1) {
        if (sscanf(line, "add %23s %lu", name, &quantity) == 2) {
            add(&cart, name, quantity);
        } else if (sscanf(line, "remove %23s", name) == 1) {
            remove_item(&cart, name);
        } else if (!strcmp(line, "save\n")) {
            if (length == room) saved = realloc(saved, (room = 2 * room + 8) * sizeof *saved);
            saved[length++] = copy(&cart);
        } else if (!strcmp(line, "undo\n") && length > 0) {
            free(cart.items);
            cart = saved[--length];
        }
    }
    free(line);
    print_cart("in the cart", &cart);
    print_cart("last saved", length ? &saved[length - 1] : &empty);
    free(cart.items);
    while (length > 0) free(saved[--length].items);
    free(saved);
    return 0;
}
