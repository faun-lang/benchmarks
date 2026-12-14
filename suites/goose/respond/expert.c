// Respond: for each of N requests write a response as JSON straight into
// one buffer used again and again, without building the response itself.
// A C translation of Goose's bench/cpp/respond.cpp (Apache-2.0), its
// streaming row, changed to take its size as an argument.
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

// One buffer for the whole run.
static Buffer out;

// A name of 3 to 10 letters. One in eight has a quote or a backslash in it.
static void put_name(uint64_t seed) {
    uint64_t r = xs_next(seed);
    size_t length = 3 + r % 8;
    bool odd = (r >> 8) % 8 == 0;
    put(&out, '"');
    for (size_t i = 0; i < length; i++) {
        r = xs_next(r);
        if (odd && i == 1) {
            put(&out, '\\');
            put(&out, r % 2 == 0 ? '"' : '\\');
        } else {
            put(&out, (char)('a' + r % 26));
        }
    }
    put(&out, '"');
}

// Two letters and four digits.
static void put_sku(uint64_t seed) {
    uint64_t r = xs_next(seed);
    put(&out, '"');
    put(&out, (char)('A' + r % 26));
    put(&out, (char)('A' + (r >> 8) % 26));
    for (int i = 0; i < 4; i++) {
        r = xs_next(r);
        put(&out, (char)('0' + r % 10));
    }
    put(&out, '"');
}

// One request, written as it is made up.
static uint64_t handle(uint64_t seed, size_t *length) {
    uint64_t first = xs_next(seed), r = first >> 16;
    size_t count = 1 + first % 8;
    out.length = 0;
    put_text(&out, "{\"id\":");
    put_number(&out, (long long)((first >> 4) % 1000000));
    put_text(&out, ",\"user\":");
    put_name(first >> 8);
    put_text(&out, ",\"items\":[");
    long long total = 0;
    for (size_t i = 0; i < count; i++) {
        r = xs_next(r);
        if (i > 0) put(&out, ',');
        long long quantity = 1 + (r >> 8) % 5, price = 100 + (r >> 16) % 99900;
        put_text(&out, "{\"sku\":");
        put_sku(r);
        put_text(&out, ",\"qty\":");
        put_number(&out, quantity);
        put_text(&out, ",\"price\":");
        put_number(&out, price);
        put(&out, '}');
        total += quantity * price;
    }
    put_text(&out, "],\"total\":");
    put_number(&out, total);
    put(&out, '}');
    *length = out.length;
    return fnv(&out);
}

static void finish(void) {
    free(out.bytes);
}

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
