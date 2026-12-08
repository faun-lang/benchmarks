// Records: build a log of events of four kinds, and add it up four times.
// A C translation of Goose's bench/cpp/records.cpp (Apache-2.0), changed to take its size as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    enum { TICK, MOVE, SAY, QUIT } kind;
    union {
        struct { int32_t id; int16_t dx, dy; } move;
        struct { int32_t id; size_t len; char *text; } say;
        struct { int32_t id; uint8_t code; } quit;
    };
} Event;

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

// A word of 4 to 15 letters written to `text`, and its length.
static size_t word(uint64_t seed, char *text) {
    uint64_t r = xs_next(seed);
    size_t n = 4 + r % 12;
    for (size_t i = 0; i < n; i++) {
        r = xs_next(r);
        text[i] = (char)('a' + r % 26);
    }
    return n;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: records SIZE\n");
        return 2;
    }
    long long n = strtoll(argv[1], NULL, 10);
    Event *log = NULL;
    size_t len = 0, room = 0;
    uint64_t r = 12345;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        uint64_t k = r % 8;
        int32_t id = (int32_t)((r >> 3) % 100000);
        Event event;
        if (k < 4) {
            event.kind = MOVE;
            event.move.id = id;
            event.move.dx = (int16_t)((long long)((r >> 20) % 201) - 100);
            event.move.dy = (int16_t)((long long)((r >> 40) % 201) - 100);
        } else if (k < 6) {
            char text[15];
            size_t len = word(r, text);
            event.kind = SAY;
            event.say.id = id;
            event.say.len = len;
            event.say.text = malloc(len);
            memcpy(event.say.text, text, len);
        } else if (k < 7) {
            event.kind = QUIT;
            event.quit.id = id;
            event.quit.code = (uint8_t)((r >> 20) % 256);
        } else {
            event.kind = TICK;
        }
        if (len == room) {
            room = room ? room * 2 : 16;
            log = realloc(log, room * sizeof *log);
        }
        log[len++] = event;
    }
    long long total = 0;
    for (int p = 0; p < 4; p++)
        for (size_t i = 0; i < len; i++) {
            const Event *e = &log[i];
            switch (e->kind) {
            case TICK: total += 1; break;
            case MOVE: total += e->move.id + e->move.dx + e->move.dy; break;
            case SAY: total += e->say.id + (long long)e->say.len + (unsigned char)e->say.text[0]; break;
            case QUIT: total += e->quit.id + e->quit.code; break;
            }
        }
    printf("%zu\n%lld\n", len, total);
    for (size_t i = 0; i < len; i++)
        if (log[i].kind == SAY) free(log[i].say.text);
    free(log);
    return 0;
}
