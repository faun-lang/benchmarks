// Respond: for each of N requests build a response, a name and a list of
// items that each own a string, write it as JSON into new text, and free
// them all.
// A C translation of Goose's bench/cpp/respond.cpp (Apache-2.0), its DTO
// row, changed to take its size as an argument.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// Text that grows as it is written to.
typedef struct {
    char *bytes;
    size_t length, room;
} Buffer;

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static void put(Buffer *out, char c) {
    if (out->length == out->room) out->bytes = realloc(out->bytes, out->room = out->room ? out->room * 2 : 16);
    out->bytes[out->length++] = c;
}

static void put_text(Buffer *out, const char *text) {
    for (; *text; text++) put(out, *text);
}

static void put_number(Buffer *out, long long number) {
    char digits[24];
    snprintf(digits, sizeof digits, "%lld", number);
    put_text(out, digits);
}

static uint64_t fnv(const Buffer *text) {
    uint64_t h = 0xcbf29ce484222325u;
    for (size_t i = 0; i < text->length; i++) h = (h ^ (unsigned char)text->bytes[i]) * 0x100000001b3u;
    return h;
}

typedef struct {
    char *sku;
    int quantity, price;
} Item;

typedef struct {
    int64_t id;
    char *user;
    Item *items;
    size_t item_count;
} Response;

// A name of 3 to 10 letters. One in eight has a quote or a backslash in it.
static char *name_of(uint64_t seed) {
    uint64_t r = xs_next(seed);
    size_t length = 3 + r % 8;
    bool odd = (r >> 8) % 8 == 0;
    char *name = malloc(length + 1);
    for (size_t i = 0; i < length; i++) {
        r = xs_next(r);
        name[i] = odd && i == 1 ? (r % 2 == 0 ? '"' : '\\') : (char)('a' + r % 26);
    }
    name[length] = '\0';
    return name;
}

// Two letters and four digits.
static char *sku_of(uint64_t seed) {
    uint64_t r = xs_next(seed);
    char *sku = malloc(7);
    sku[0] = (char)('A' + r % 26);
    sku[1] = (char)('A' + (r >> 8) % 26);
    for (int i = 2; i < 6; i++) {
        r = xs_next(r);
        sku[i] = (char)('0' + r % 10);
    }
    sku[6] = '\0';
    return sku;
}

static Item *make_items(uint64_t seed, size_t count) {
    Item *items = malloc(count * sizeof *items);
    uint64_t r = seed;
    for (size_t i = 0; i < count; i++) {
        r = xs_next(r);
        items[i] = (Item){sku_of(r), (int)(1 + (r >> 8) % 5), (int)(100 + (r >> 16) % 99900)};
    }
    return items;
}

static void put_string(Buffer *out, const char *text) {
    put(out, '"');
    for (; *text; text++) {
        if (*text == '"' || *text == '\\') put(out, '\\');
        put(out, *text);
    }
    put(out, '"');
}

static Buffer render(const Response *response) {
    Buffer out = {0};
    put_text(&out, "{\"id\":");
    put_number(&out, response->id);
    put_text(&out, ",\"user\":");
    put_string(&out, response->user);
    put_text(&out, ",\"items\":[");
    long long total = 0;
    for (size_t i = 0; i < response->item_count; i++) {
        const Item *item = &response->items[i];
        if (i > 0) put(&out, ',');
        put_text(&out, "{\"sku\":");
        put_string(&out, item->sku);
        put_text(&out, ",\"qty\":");
        put_number(&out, item->quantity);
        put_text(&out, ",\"price\":");
        put_number(&out, item->price);
        put(&out, '}');
        total += (long long)item->quantity * item->price;
    }
    put_text(&out, "],\"total\":");
    put_number(&out, total);
    put(&out, '}');
    return out;
}

// One request: the response and its text are made, and then freed.
static uint64_t handle(uint64_t seed, size_t *length) {
    uint64_t r = xs_next(seed);
    size_t count = 1 + r % 8;
    Response response = {(int64_t)((r >> 4) % 1000000), name_of(r >> 8), make_items(r >> 16, count), count};
    Buffer out = render(&response);
    uint64_t hash = fnv(&out);
    *length = out.length;
    free(out.bytes);
    for (size_t i = 0; i < count; i++) free(response.items[i].sku);
    free(response.items);
    free(response.user);
    return hash;
}

static void finish(void) {}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: respond REQUESTS\n");
        return 2;
    }
    long long n = strtoll(argv[1], NULL, 10), bytes = 0;
    uint64_t seed = 12345, h = 0;
    for (long long i = 0; i < n; i++) {
        seed = xs_next(seed);
        size_t length;
        h ^= handle(seed, &length) * 31 + (uint64_t)i;
        bytes += length;
    }
    printf("%lld\n%lld\n%llu\n", n, bytes, (unsigned long long)h);
    finish();
    return 0;
}
