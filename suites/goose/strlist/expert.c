// String list: split a text into words kept as where each starts and ends, and scan them four times.
// A C translation of Goose's bench/cpp/strlist.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    char *bytes;
    size_t len, room;
} Text;

static void put(Text *text, char byte) {
    if (text->len == text->room) {
        text->room = text->room ? text->room * 2 : 16;
        text->bytes = realloc(text->bytes, text->room);
    }
    text->bytes[text->len++] = byte;
}

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: strlist SIZE\n");
        return 2;
    }
    long long n = strtoll(argv[1], NULL, 10);
    Text text = {0};
    uint64_t r = 12345;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        long long length = 3 + (long long)(r % 18);
        for (long long j = 0; j < length; j++) {
            r = xs_next(r);
            put(&text, (char)('a' + r % 26));
        }
        put(&text, ' ');
    }
    // Each word's start and end in the text: no word is an object of its own.
    uint32_t *offsets = NULL;
    size_t len = 0, room = 0;
    for (size_t i = 0; i < text.len;) {
        size_t start = i;
        while (i < text.len && text.bytes[i] != ' ') i++;
        if (len == room) {
            room = room ? room * 2 : 16;
            offsets = realloc(offsets, room * sizeof *offsets);
        }
        offsets[len++] = (uint32_t)start;
        offsets[len++] = (uint32_t)i;
        while (i < text.len && text.bytes[i] == ' ') i++;
    }
    long long total = 0;
    for (int p = 0; p < 4; p++)
        for (size_t k = 0; k < len; k += 2) {
            uint32_t start = offsets[k], end = offsets[k + 1];
            total += (long long)(end - start) + (unsigned char)text.bytes[start] + (unsigned char)text.bytes[end - 1];
        }
    printf("%zu\n%lld\n", len / 2, total);
    free(offsets);
    free(text.bytes);
    return 0;
}
