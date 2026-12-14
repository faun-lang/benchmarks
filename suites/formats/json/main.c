// JSON: parse a document from standard input, and count what it holds.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum kind { NUL, BOOLEAN, INT, FLOAT, STRING, ARRAY, OBJECT };

typedef struct Json Json;

struct Json {
    enum kind kind;
    union {
        int boolean;
        int64_t integer;
        double number;
        struct {
            char *bytes;
            size_t length;
        } string;
        // An array's elements, or an object's values with their names.
        struct {
            Json **items;
            char **names;
            size_t *name_lengths;
            size_t length;
        } list;
    };
};

static const unsigned char *text, *end;

static void fail(const char *why) {
    fprintf(stderr, "%s\n", why);
    exit(1);
}

static void skip(void) {
    while (text < end && (*text == ' ' || *text == '\t' || *text == '\n' || *text == '\r')) text++;
}

static Json *node(enum kind kind) {
    Json *json = calloc(1, sizeof *json);
    if (!json) fail("out of memory");
    json->kind = kind;
    return json;
}

static void *grown(void *items, size_t length, size_t size) {
    // Doubled at each power of two.
    if (length & (length - 1)) return items;
    void *more = realloc(items, (length ? 2 * length : 1) * size);
    if (!more) fail("out of memory");
    return more;
}

static unsigned hex(void) {
    if (end - text < 4) fail("unexpected end");
    unsigned code = 0;
    for (int i = 0; i < 4; i++) {
        unsigned char c = *text++;
        code = code * 16 + (c >= 'a' ? c - 'a' + 10 : c >= 'A' ? c - 'A' + 10 : c - '0');
    }
    return code;
}

// A string's bytes, its escapes decoded to UTF-8.
static char *string(size_t *length) {
    text++;
    char *out = NULL;
    size_t used = 0, room = 0;
    for (;;) {
        if (text >= end) fail("unclosed string");
        if (used + 4 >= room) {
            room = room ? 2 * room : 16;
            out = realloc(out, room);
            if (!out) fail("out of memory");
        }
        unsigned char c = *text++;
        if (c == '"') break;
        if (c != '\\') {
            out[used++] = (char)c;
            continue;
        }
        if (text >= end) fail("unclosed string");
        unsigned code;
        switch (*text++) {
        case '"': code = '"'; break;
        case '\\': code = '\\'; break;
        case '/': code = '/'; break;
        case 'b': code = '\b'; break;
        case 'f': code = '\f'; break;
        case 'n': code = '\n'; break;
        case 'r': code = '\r'; break;
        case 't': code = '\t'; break;
        case 'u':
            code = hex();
            // A surrogate pair is one character in two escapes.
            if (code >= 0xd800 && code < 0xdc00) {
                if (end - text < 2 || text[0] != '\\' || text[1] != 'u') fail("lone surrogate");
                text += 2;
                code = 0x10000 + ((code - 0xd800) << 10) + (hex() - 0xdc00);
            }
            break;
        default: fail("bad escape");
        }
        if (code < 0x80) {
            out[used++] = (char)code;
        } else if (code < 0x800) {
            out[used++] = (char)(0xc0 | code >> 6);
            out[used++] = (char)(0x80 | (code & 0x3f));
        } else if (code < 0x10000) {
            out[used++] = (char)(0xe0 | code >> 12);
            out[used++] = (char)(0x80 | (code >> 6 & 0x3f));
            out[used++] = (char)(0x80 | (code & 0x3f));
        } else {
            out[used++] = (char)(0xf0 | code >> 18);
            out[used++] = (char)(0x80 | (code >> 12 & 0x3f));
            out[used++] = (char)(0x80 | (code >> 6 & 0x3f));
            out[used++] = (char)(0x80 | (code & 0x3f));
        }
    }
    *length = used;
    return out;
}

static Json *value(void);

// An array's elements, or with `names` an object's members, up to `close`.
static Json *list(enum kind kind, char close) {
    Json *json = node(kind);
    text++;
    skip();
    if (text < end && *text == close) {
        text++;
        return json;
    }
    for (;;) {
        size_t n = json->list.length;
        json->list.items = grown(json->list.items, n, sizeof(Json *));
        if (kind == OBJECT) {
            json->list.names = grown(json->list.names, n, sizeof(char *));
            json->list.name_lengths = grown(json->list.name_lengths, n, sizeof(size_t));
            skip();
            if (text >= end || *text != '"') fail("expected a name");
            json->list.names[n] = string(&json->list.name_lengths[n]);
            skip();
            if (text >= end || *text != ':') fail("expected :");
            text++;
        }
        json->list.items[n] = value();
        json->list.length = n + 1;
        skip();
        if (text < end && *text == ',') {
            text++;
        } else if (text < end && *text == close) {
            text++;
            return json;
        } else {
            fail("expected , or the list's end");
        }
    }
}

static Json *literal(const char *word, Json *json) {
    size_t length = strlen(word);
    if ((size_t)(end - text) < length || memcmp(text, word, length)) fail("unexpected token");
    text += length;
    return json;
}

static Json *number(void) {
    const unsigned char *start = text;
    int fraction = 0;
    while (text < end && strchr("+-0123456789.eE", *text)) {
        if (*text == '.' || *text == 'e' || *text == 'E') fraction = 1;
        text++;
    }
    char written[64];
    size_t length = (size_t)(text - start);
    if (length >= sizeof written) fail("number too long");
    memcpy(written, start, length);
    written[length] = 0;
    Json *json = node(fraction ? FLOAT : INT);
    if (fraction) json->number = strtod(written, NULL);
    else json->integer = strtoll(written, NULL, 10);
    return json;
}

static Json *value(void) {
    skip();
    if (text >= end) fail("unexpected end");
    switch (*text) {
    case '{': return list(OBJECT, '}');
    case '[': return list(ARRAY, ']');
    case '"': {
        Json *json = node(STRING);
        json->string.bytes = string(&json->string.length);
        return json;
    }
    case 't': {
        Json *json = node(BOOLEAN);
        json->boolean = 1;
        return literal("true", json);
    }
    case 'f': return literal("false", node(BOOLEAN));
    case 'n': return literal("null", node(NUL));
    default:
        if (*text == '-' || (*text >= '0' && *text <= '9')) return number();
        fail("unexpected token");
        return NULL;
    }
}

// How many values, the sum of the integers, and the bytes of the strings,
// member names included.
typedef struct {
    uint64_t values, strings;
    int64_t ints;
} Tally;

static void add(Tally *tally, const Json *json) {
    tally->values++;
    switch (json->kind) {
    case INT: tally->ints += json->integer; break;
    case STRING: tally->strings += json->string.length; break;
    case ARRAY:
    case OBJECT:
        for (size_t i = 0; i < json->list.length; i++) {
            if (json->kind == OBJECT) tally->strings += json->list.name_lengths[i];
            add(tally, json->list.items[i]);
        }
        break;
    default: break;
    }
}

static void release(Json *json) {
    if (json->kind == STRING) free(json->string.bytes);
    if (json->kind == ARRAY || json->kind == OBJECT) {
        for (size_t i = 0; i < json->list.length; i++) {
            if (json->kind == OBJECT) free(json->list.names[i]);
            release(json->list.items[i]);
        }
        free(json->list.items);
        free(json->list.names);
        free(json->list.name_lengths);
    }
    free(json);
}

int main(void) {
    size_t length = 0, room = 1 << 16;
    unsigned char *input = malloc(room);
    size_t read;
    while (input && (read = fread(input + length, 1, room - length, stdin)) > 0) {
        length += read;
        if (length == room) input = realloc(input, room *= 2);
    }
    if (!input || ferror(stdin)) return 1;
    text = input;
    end = input + length;
    Json *document = value();
    skip();
    if (text != end) fail("text after the document");
    Tally tally = {0};
    add(&tally, document);
    printf("values %llu ints %lld strings %llu\n", (unsigned long long)tally.values,
           (long long)tally.ints, (unsigned long long)tally.strings);
    release(document);
    free(input);
    return 0;
}
