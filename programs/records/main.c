// Records: log events of four kinds, and add the log up ten times.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    enum { TICK, MOVE, SAY, QUIT } kind;
    union {
        struct {
            int32_t id;
            int16_t dx, dy;
        } move;
        struct {
            int32_t id;
            uint8_t length;
            char *word;
        } say;
        struct {
            int32_t id;
            uint8_t code;
        } quit;
    };
} Event;

static uint64_t state;

// SplitMix64.
static uint64_t next_random(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static Event random_event(void) {
    Event e = {TICK};
    uint64_t kind = next_random() % 8;
    if (kind < 4) {
        e.kind = MOVE;
        e.move.id = next_random() % 100000;
        e.move.dx = (int16_t)(next_random() % 201) - 100;
        e.move.dy = (int16_t)(next_random() % 201) - 100;
    } else if (kind < 6) {
        e.kind = SAY;
        e.say.id = next_random() % 100000;
        e.say.length = 4 + next_random() % 12;
        e.say.word = malloc(e.say.length);
        for (int i = 0; i < e.say.length; i++) e.say.word[i] = 'a' + next_random() % 26;
    } else if (kind < 7) {
        e.kind = QUIT;
        e.quit.id = next_random() % 100000;
        e.quit.code = next_random() % 256;
    }
    return e;
}

static int64_t weight(const Event *e, int pass) {
    switch (e->kind) {
    case TICK:
        return 1;
    case MOVE:
        return e->move.id + pass * e->move.dx + e->move.dy;
    case SAY:
        return e->say.id + pass * e->say.length + e->say.word[0];
    case QUIT:
        return e->quit.id + pass * e->quit.code;
    }
    return 0;
}

int main(int argc, char **argv) {
    long n = argc > 1 ? atol(argv[1]) : 1000;
    Event *log = malloc(n * sizeof(Event));
    for (long i = 0; i < n; i++) log[i] = random_event();

    int64_t total = 0;
    for (int pass = 0; pass < 10; pass++) {
        for (long i = 0; i < n; i++) total += weight(&log[i], pass);
    }
    printf("%lld\n", (long long)total);

    for (long i = 0; i < n; i++) {
        if (log[i].kind == SAY) free(log[i].say.word);
    }
    free(log);
}
