// Calculator: work out lines such as `let x = 2; x * (3 + 4)`.
#include <ctype.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { MAX_NAMES = 16 };

typedef struct {
    const char *text;
    size_t length;
    int64_t value;
} Name;

typedef struct {
    const char *at;
    Name names[MAX_NAMES];
    size_t length;
} Parser;

// Each of these moves the parser past what it reads, and returns whether it
// could. What it read is in `value`.
static bool sum(Parser *parser, int64_t *value);

static bool accept(Parser *parser, const char *text) {
    size_t length = strlen(text);
    while (*parser->at == ' ') parser->at++;
    if (strncmp(parser->at, text, length)) return false;
    parser->at += length;
    return true;
}

static Name word(Parser *parser) {
    while (*parser->at == ' ') parser->at++;
    Name name = {.text = parser->at};
    while (isalpha((unsigned char)*parser->at)) parser->at++;
    name.length = parser->at - name.text;
    return name;
}

// The last of a name's values is the one it has.
static bool look_up(const Parser *parser, Name name, int64_t *value) {
    for (size_t i = parser->length; i-- > 0;) {
        const Name *known = &parser->names[i];
        if (known->length == name.length && !strncmp(known->text, name.text, name.length)) {
            *value = known->value;
            return true;
        }
    }
    return false;
}

static bool atom(Parser *parser, int64_t *value) {
    if (accept(parser, "(")) return sum(parser, value) && accept(parser, ")");
    if (!isdigit((unsigned char)*parser->at)) {
        Name name = word(parser);
        return name.length > 0 && look_up(parser, name, value);
    }
    for (*value = 0; isdigit((unsigned char)*parser->at); parser->at++)
        *value = *value * 10 + (*parser->at - '0');
    return true;
}

static bool product(Parser *parser, int64_t *value) {
    int64_t next;
    if (!atom(parser, value)) return false;
    while (accept(parser, "*")) {
        if (!atom(parser, &next)) return false;
        *value *= next;
    }
    return true;
}

static bool sum(Parser *parser, int64_t *value) {
    int64_t next;
    if (!product(parser, value)) return false;
    for (;;) {
        bool adding = accept(parser, "+");
        if (!adding && !accept(parser, "-")) return true;
        if (!product(parser, &next)) return false;
        *value += adding ? next : -next;
    }
}

static bool line(Parser *parser, int64_t *value) {
    while (accept(parser, "let ")) {
        Name name = word(parser);
        if (!accept(parser, "=") || !sum(parser, &name.value) || !accept(parser, ";")) return false;
        if (parser->length == MAX_NAMES) return false;
        parser->names[parser->length++] = name;
    }
    return sum(parser, value) && (accept(parser, "\n") || !*parser->at);
}

int main(void) {
    char *text = NULL;
    size_t capacity = 0;
    while (getline(&text, &capacity, stdin) != -1) {
        Parser parser = {.at = text};
        int64_t value;
        if (line(&parser, &value)) printf("%" PRId64 "\n", value);
        else puts("error");
    }
    free(text);
    return 0;
}
