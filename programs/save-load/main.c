// Save and load: change players at random, save them all as text, and load them back.
#define _DEFAULT_SOURCE
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static const char *item_names[16] = {
    "sword", "shield", "bow", "arrow", "potion", "scroll", "ring", "amulet",
    "helmet", "boots", "gloves", "cloak", "lantern", "rope", "map", "key",
};

// A player's name and items point into the text it was loaded from, or at
// `item_names`, so the text is kept until they are saved.
typedef struct {
    const char *name;
    int64_t level, gold, x, y;
    const char **items;
    size_t count, capacity;
} Player;

static uint64_t state = 0;

static uint64_t next(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static void add_item(Player *player, const char *item) {
    if (player->count == player->capacity) {
        player->capacity = player->capacity ? player->capacity * 2 : 4;
        player->items = realloc(player->items, player->capacity * sizeof *player->items);
    }
    player->items[player->count++] = item;
}

static void change(Player *players, size_t n) {
    Player *player = &players[next() % n];
    switch (next() % 5) {
    case 0:
        player->x += (int64_t)(next() % 21) - 10;
        player->y += (int64_t)(next() % 21) - 10;
        break;
    case 1:
        player->gold += (int64_t)(next() % 1000) - 400;
        break;
    case 2:
        add_item(player, item_names[next() % 16]);
        break;
    case 3:
        if (player->count) memmove(player->items, player->items + 1, --player->count * sizeof *player->items);
        break;
    case 4:
        player->level++;
        break;
    }
}

static char *save(const Player *players, size_t n, size_t *length) {
    char *text;
    FILE *out = open_memstream(&text, length);
    for (size_t i = 0; i < n; i++) {
        const Player *p = &players[i];
        fprintf(out, "%s %" PRId64 " %" PRId64 " %" PRId64 " %" PRId64 " ", p->name, p->level, p->gold, p->x, p->y);
        for (size_t j = 0; j < p->count; j++) {
            if (j) fputc(',', out);
            fputs(p->items[j], out);
        }
        fputc('\n', out);
    }
    fclose(out);
    return text;
}

// Splits `text` in place, as `strsep` does.
static Player *load(char *text, size_t n) {
    Player *players = calloc(n, sizeof *players);
    for (size_t i = 0; i < n; i++) {
        Player *p = &players[i];
        char *line = strsep(&text, "\n");
        p->name = strsep(&line, " ");
        p->level = strtoll(strsep(&line, " "), NULL, 10);
        p->gold = strtoll(strsep(&line, " "), NULL, 10);
        p->x = strtoll(strsep(&line, " "), NULL, 10);
        p->y = strtoll(strsep(&line, " "), NULL, 10);
        if (*line)
            for (char *item; (item = strsep(&line, ","));) add_item(p, item);
    }
    return players;
}

static void free_players(Player *players, size_t n) {
    for (size_t i = 0; i < n; i++) free(players[i].items);
    free(players);
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    char *names = malloc(n * 11);
    Player *players = calloc(n, sizeof *players);
    for (size_t i = 0; i < n; i++) {
        char *name = &names[i * 11];
        size_t length = 3 + next() % 8;
        for (size_t j = 0; j < length; j++) name[j] = 'a' + next() % 26;
        name[length] = '\0';
        players[i] = (Player){.name = name, .level = 1, .gold = 100};
    }
    size_t length;
    char *text = save(players, n, &length);
    free_players(players, n);
    free(names);

    for (int round = 0; round < 20; round++) {
        players = load(text, n);
        for (size_t i = 0; i < n; i++) change(players, n);
        char *saved = save(players, n, &length);
        free_players(players, n);
        free(text);
        text = saved;
    }

    uint64_t hash = 14695981039346656037u;
    for (size_t i = 0; i < length; i++) hash = (hash ^ (unsigned char)text[i]) * 1099511628211u;
    printf("bytes %zu\nhash %" PRIu64 "\n", length, hash);
    free(text);
}
