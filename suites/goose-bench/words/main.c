// Words: make a text of N words, and count how often each occurs in a hash
// map that owns a copy of each word it holds.
// Goose's bench/cpp/words.cpp, VARIANT 0, in C (Apache-2.0): see the suite's README for what differs.
// Word frequency counting: see bench/goose/words.goose.
//   unordered_map<string,int> -- the idiomatic one; every distinct key is
//   copied into a separately allocated node.
// C has no hash map, so this has one of its own: open addressing with linear
// probing, by FNV-1a, doubled when half full.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    char *first; // NULL in an empty slot
    int32_t second;
} Slot;

typedef struct {
    Slot *slots;
    size_t capacity, size;
} Map;

static uint64_t hash(const char *key) {
    uint64_t h = 14695981039346656037u;
    for (; *key; key++) h = (h ^ (unsigned char)*key) * 1099511628211u;
    return h;
}

// The slot that holds `key`, or the empty one where it would go.
static Slot *slot(Slot *slots, size_t capacity, const char *key) {
    size_t at = hash(key) & (capacity - 1);
    while (slots[at].first && strcmp(slots[at].first, key)) at = (at + 1) & (capacity - 1);
    return &slots[at];
}

static void grow(Map *map) {
    size_t capacity = map->capacity ? map->capacity * 2 : 64;
    Slot *slots = calloc(capacity, sizeof *slots);
    for (size_t i = 0; i < map->capacity; i++)
        if (map->slots[i].first) *slot(slots, capacity, map->slots[i].first) = map->slots[i];
    free(map->slots);
    map->slots = slots;
    map->capacity = capacity;
}

// map[key]: the count of `key`, which a key not yet there starts at 0.
static int32_t *at(Map *map, const char *key) {
    if (2 * (map->size + 1) > map->capacity) grow(map);
    Slot *found = slot(map->slots, map->capacity, key);
    if (!found->first) {
        found->first = strdup(key);
        map->size++;
    }
    return &found->second;
}

static inline uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static inline uint64_t xs_mod(uint64_t x, uint64_t k) { return x % k; }

static inline void emit(long long v) { printf("%lld\n", v); }

// std::string: a growing buffer of chars.
typedef struct {
    char *data;
    size_t size, cap;
} String;

static void string_push(String *s, char c) {
    if (s->size == s->cap) {
        s->cap = s->cap ? s->cap * 2 : 1;
        s->data = realloc(s->data, s->cap);
    }
    s->data[s->size++] = c;
}

static void string_append(String *s, const char *data, size_t size) {
    if (s->size + size > s->cap) {
        while (s->size + size > s->cap) s->cap = s->cap ? s->cap * 2 : 1;
        s->data = realloc(s->data, s->cap);
    }
    memcpy(s->data + s->size, data, size);
    s->size += size;
}

// std::string_view: a part of another string.
typedef struct {
    const char *data;
    size_t size;
} StringView;

int main(int argc, char **argv) {
    long long n = strtoll(argv[1], NULL, 10);
    const long long vocab = n / 10 + 16;
    uint64_t r = 12345;

    String *dict = malloc((size_t)vocab * sizeof *dict);
    size_t dict_size = 0;
    for (long long i = 0; i < vocab; i++) {
        String w = {0};
        r = xs_next(r);
        long long len = 3 + (long long)xs_mod(r, 12);
        for (long long j = 0; j < len; j++) { r = xs_next(r); string_push(&w, (char)('a' + xs_mod(r, 26))); }
        dict[dict_size++] = w;
    }
    String text = {0};
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        uint64_t a = xs_mod(r, (uint64_t)vocab);
        const String *w = &dict[(size_t)((a * a) / (uint64_t)vocab)];
        string_append(&text, w->data, w->size);
        string_push(&text, ' ');
    }
    const size_t tl = text.size;
    StringView *words = NULL;
    size_t words_size = 0, words_cap = 0;
    for (size_t i = 0; i < tl; ) {
        size_t start = i;
        while (i < tl && text.data[i] != ' ') i++;
        if (words_size == words_cap) {
            words_cap = words_cap ? words_cap * 2 : 1;
            words = realloc(words, words_cap * sizeof *words);
        }
        words[words_size++] = (StringView){text.data + start, i - start};
        while (i < tl && text.data[i] == ' ') i++;
    }

    long long distinct = 0, total = 0;
    Map map = {0};
    String key = {0};
    for (size_t i = 0; i < words_size; i++) {
        // std::string(w): the word, ended as C ends a string, to look up.
        key.size = 0;
        string_append(&key, words[i].data, words[i].size);
        string_push(&key, '\0');
        (*at(&map, key.data))++;
    }
    distinct = (long long)map.size;
    for (size_t i = 0; i < map.capacity; i++) {
        const Slot *s = &map.slots[i];
        if (s->first)
            total += (long long)s->second * ((long long)strlen(s->first) + (unsigned char)s->first[0]);
    }
    emit((long long)words_size);
    emit(distinct);
    emit(total);
    for (size_t i = 0; i < map.capacity; i++) free(map.slots[i].first);
    free(map.slots);
    free(key.data);
    free(words);
    free(text.data);
    for (size_t i = 0; i < dict_size; i++) free(dict[i].data);
    free(dict);
    return 0;
}
