// Respond: build a response to each request, write it out as JSON, and drop both.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static const char NAME_CHARS[] = "abcdefghijklmnopqrstuvwxyz\"\\";
static const char SKU_CHARS[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";

typedef struct {
    char *sku;
    uint64_t quantity, price;
} Item;

typedef struct {
    uint64_t id;
    char *user;
    Item *items;
    size_t count;
} Response;

typedef struct {
    char *data;
    size_t length, capacity;
} Text;

static uint64_t state;

// SplitMix64.
static uint64_t next_random(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static char *random_text(const char *chars, size_t choices, size_t length) {
    char *text = malloc(length + 1);
    for (size_t i = 0; i < length; i++) text[i] = chars[next_random() % choices];
    text[length] = '\0';
    return text;
}

static Response request(void) {
    Response r;
    r.id = next_random() % 1000000;
    r.user = random_text(NAME_CHARS, 28, 3 + next_random() % 8);
    r.count = 1 + next_random() % 8;
    r.items = malloc(r.count * sizeof(Item));
    for (size_t i = 0; i < r.count; i++) {
        r.items[i].sku = random_text(SKU_CHARS, 36, 4 + next_random() % 5);
        r.items[i].quantity = 1 + next_random() % 5;
        r.items[i].price = 100 + next_random() % 99900;
    }
    return r;
}

static void append(Text *t, const char *s, size_t length) {
    if (t->length + length > t->capacity) {
        while (t->length + length > t->capacity) t->capacity = t->capacity ? 2 * t->capacity : 64;
        t->data = realloc(t->data, t->capacity);
    }
    memcpy(t->data + t->length, s, length);
    t->length += length;
}

static void append_text(Text *t, const char *s) { append(t, s, strlen(s)); }

static void append_number(Text *t, uint64_t n) {
    char digits[24];
    append(t, digits, snprintf(digits, sizeof digits, "%llu", (unsigned long long)n));
}

static void append_quoted(Text *t, const char *s) {
    append(t, "\"", 1);
    for (; *s; s++) {
        if (*s == '"' || *s == '\\') append(t, "\\", 1);
        append(t, s, 1);
    }
    append(t, "\"", 1);
}

static Text to_json(const Response *r) {
    Text t = {0};
    uint64_t total = 0;
    append_text(&t, "{\"id\":");
    append_number(&t, r->id);
    append_text(&t, ",\"user\":");
    append_quoted(&t, r->user);
    append_text(&t, ",\"items\":[");
    for (size_t i = 0; i < r->count; i++) {
        const Item *item = &r->items[i];
        if (i > 0) append_text(&t, ",");
        append_text(&t, "{\"sku\":");
        append_quoted(&t, item->sku);
        append_text(&t, ",\"qty\":");
        append_number(&t, item->quantity);
        append_text(&t, ",\"price\":");
        append_number(&t, item->price);
        append_text(&t, "}");
        total += item->quantity * item->price;
    }
    append_text(&t, "],\"total\":");
    append_number(&t, total);
    append_text(&t, "}");
    return t;
}

static void drop(Response *r) {
    for (size_t i = 0; i < r->count; i++) free(r->items[i].sku);
    free(r->items);
    free(r->user);
}

int main(int argc, char **argv) {
    long requests = argc > 1 ? atol(argv[1]) : 1000;
    uint64_t bytes = 0, hash = 0xcbf29ce484222325;
    for (long i = 0; i < requests; i++) {
        Response r = request();
        Text json = to_json(&r);
        bytes += json.length;
        // FNV-1a.
        for (size_t j = 0; j < json.length; j++) hash = (hash ^ (unsigned char)json.data[j]) * 0x100000001b3;
        free(json.data);
        drop(&r);
    }
    printf("%llu\n%llu\n", (unsigned long long)bytes, (unsigned long long)hash);
}
