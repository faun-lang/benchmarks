// Json: parse a JSON document again and again into a tree of values.
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct Value Value;
typedef struct Member Member;

struct Value {
    enum { NUL, BOOLEAN, NUMBER, STRING, ARRAY, OBJECT } kind;
    union {
        bool boolean;
        long number;
        char *string;
        struct {
            Value *items;
            size_t count;
        } array;
        struct {
            Member *members;
            size_t count;
        } object;
    };
};

struct Member {
    char *name;
    Value value;
};

static const char *at;

static void fail(void) {
    fputs("malformed JSON\n", stderr);
    exit(1);
}

// The next byte that is not a space, 0 at the end.
static char peek(void) {
    while (*at == ' ' || *at == '\n' || *at == '\r' || *at == '\t') at++;
    return *at;
}

static bool accept(char byte) {
    if (peek() != byte) return false;
    at++;
    return true;
}

static void expect(char byte) {
    if (!accept(byte)) fail();
}

static void literal(const char *word) {
    size_t length = strlen(word);
    if (strncmp(at, word, length) != 0) fail();
    at += length;
}

static char *string(void) {
    expect('"');
    const char *end = strchr(at, '"');
    if (!end) fail();
    char *copy = strndup(at, end - at);
    at = end + 1;
    return copy;
}

// Room for one more element after `count`, the room doubling whenever the
// count reaches a power of two.
static void *grown(void *elements, size_t count, size_t size) {
    if (count & (count - 1)) return elements;
    return realloc(elements, (count ? 2 * count : 1) * size);
}

static Value parse_value(void) {
    Value value = {0};
    switch (peek()) {
    case 'n':
        literal("null");
        value.kind = NUL;
        break;
    case 't':
    case 'f':
        value.kind = BOOLEAN;
        value.boolean = *at == 't';
        literal(value.boolean ? "true" : "false");
        break;
    case '"':
        value.kind = STRING;
        value.string = string();
        break;
    case '[':
        at++;
        value.kind = ARRAY;
        if (peek() != ']') {
            do {
                value.array.items = grown(value.array.items, value.array.count, sizeof(Value));
                value.array.items[value.array.count++] = parse_value();
            } while (accept(','));
        }
        expect(']');
        break;
    case '{':
        at++;
        value.kind = OBJECT;
        if (peek() != '}') {
            do {
                value.object.members = grown(value.object.members, value.object.count, sizeof(Member));
                Member *member = &value.object.members[value.object.count++];
                member->name = string();
                expect(':');
                member->value = parse_value();
            } while (accept(','));
        }
        expect('}');
        break;
    default: {
        char *end;
        value.kind = NUMBER;
        value.number = strtol(at, &end, 10);
        if (end == at) fail();
        at = end;
    }
    }
    return value;
}

typedef struct {
    long values, bytes, sum;
} Totals;

// Count a value and everything in it: the bytes of each string and name, and each number.
static void add(Totals *totals, const Value *value) {
    totals->values++;
    switch (value->kind) {
    case NUMBER:
        totals->sum += value->number;
        break;
    case STRING:
        totals->bytes += strlen(value->string);
        break;
    case ARRAY:
        for (size_t i = 0; i < value->array.count; i++) add(totals, &value->array.items[i]);
        break;
    case OBJECT:
        for (size_t i = 0; i < value->object.count; i++) {
            totals->bytes += strlen(value->object.members[i].name);
            add(totals, &value->object.members[i].value);
        }
        break;
    default:
        break;
    }
}

static void release(Value *value) {
    switch (value->kind) {
    case STRING:
        free(value->string);
        break;
    case ARRAY:
        for (size_t i = 0; i < value->array.count; i++) release(&value->array.items[i]);
        free(value->array.items);
        break;
    case OBJECT:
        for (size_t i = 0; i < value->object.count; i++) {
            free(value->object.members[i].name);
            release(&value->object.members[i].value);
        }
        free(value->object.members);
        break;
    default:
        break;
    }
}

int main(int argc, char **argv) {
    long runs = argc > 1 ? atol(argv[1]) : 1;
    char *document = NULL;
    size_t capacity = 0;
    ssize_t length = getdelim(&document, &capacity, '\0', stdin);
    if (length < 0) return 1;

    char *text = malloc(length + 32);
    Totals totals = {0};
    for (long run = 0; run < runs; run++) {
        sprintf(text, "[%ld,%s]", run, document);
        at = text;
        Value value = parse_value();
        if (peek() != 0) fail();
        add(&totals, &value);
        release(&value);
    }
    printf("%ld %ld %ld\n", totals.values, totals.bytes, totals.sum);
    free(text);
    free(document);
}
