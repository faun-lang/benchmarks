// String list: split a text into words that own their bytes, and scan them four times.
// A C translation of Goose's bench/cpp/strlist.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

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

typedef struct {
    char *bytes;
    size_t len;
} Word;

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
    Word *words = NULL;
    size_t count = 0, room = 0;
    for (size_t i = 0; i < text.len;) {
        size_t start = i;
        while (i < text.len && text.bytes[i] != ' ') i++;
        if (count == room) {
            room = room ? room * 2 : 16;
            words = realloc(words, room * sizeof *words);
        }
        char *copy = malloc(i - start);
        memcpy(copy, text.bytes + start, i - start);
        words[count++] = (Word){copy, i - start};
        while (i < text.len && text.bytes[i] == ' ') i++;
    }
    long long total = 0;
    for (int p = 0; p < 4; p++)
        for (size_t k = 0; k < count; k++) {
            Word w = words[k];
            total += (long long)w.len + (unsigned char)w.bytes[0] + (unsigned char)w.bytes[w.len - 1];
        }
    printf("%zu\n%lld\n", count, total);
    for (size_t k = 0; k < count; k++) free(words[k].bytes);
    free(words);
    free(text.bytes);
    return 0;
}
