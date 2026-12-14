// Interpreter: parse a small Lisp into trees, and walk them to run it.
#include <ctype.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { MAX_NAMES = 64 };

typedef enum { NUMBER, ARGUMENT, IF, ADD, SUBTRACT, MULTIPLY, REMAINDER, LESS, CALL } Kind;

typedef struct Expr {
    Kind kind;
    uint64_t number; // a number's value, or the index of an argument or function
    size_t length;
    struct Expr **parts; // an operator's operands, or a call's arguments
} Expr;

typedef struct {
    char *names[MAX_NAMES];
    size_t length;
} Names;

static Names functions;
static Expr *bodies[MAX_NAMES];
static char token[256];

static void fail(const char *message) {
    fprintf(stderr, "%s: %s\n", message, token);
    exit(1);
}

// Read the next token: a parenthesis, a word, or nothing at the end.
static void advance(void) {
    int c = getchar();
    size_t length = 0;
    while (isspace(c)) c = getchar();
    if (c == '(' || c == ')') {
        token[length++] = c;
    } else {
        while (c != EOF && !isspace(c) && c != '(' && c != ')') {
            if (length + 1 == sizeof token) fail("name too long");
            token[length++] = c;
            c = getchar();
        }
        ungetc(c, stdin);
    }
    token[length] = '\0';
}

static void expect(const char *wanted) {
    if (strcmp(token, wanted)) fail("unexpected token");
    advance();
}

static void add_name(Names *names) {
    if (names->length == MAX_NAMES) fail("too many names");
    names->names[names->length++] = strdup(token);
    advance();
}

static size_t find(const Names *names) {
    for (size_t i = 0; i < names->length; i++)
        if (!strcmp(names->names[i], token)) return i;
    fail("unknown name");
    return 0;
}

static Expr *new_expr(Kind kind, uint64_t number) {
    Expr *expr = malloc(sizeof *expr);
    *expr = (Expr){.kind = kind, .number = number};
    return expr;
}

static Kind operator_kind(void) {
    if (!strcmp(token, "if")) return IF;
    if (!strcmp(token, "+")) return ADD;
    if (!strcmp(token, "-")) return SUBTRACT;
    if (!strcmp(token, "*")) return MULTIPLY;
    if (!strcmp(token, "%")) return REMAINDER;
    if (!strcmp(token, "<")) return LESS;
    return CALL;
}

static Expr *parse(const Names *parameters) {
    Expr *expr;
    if (isdigit((unsigned char)token[0])) {
        expr = new_expr(NUMBER, strtoull(token, NULL, 10));
        advance();
        return expr;
    }
    if (strcmp(token, "(")) {
        expr = new_expr(ARGUMENT, find(parameters));
        advance();
        return expr;
    }
    advance();
    Kind kind = operator_kind();
    expr = new_expr(kind, kind == CALL ? find(&functions) : 0);
    advance();
    while (strcmp(token, ")")) {
        if (!token[0]) fail("unexpected end");
        expr->parts = realloc(expr->parts, (expr->length + 1) * sizeof *expr->parts);
        expr->parts[expr->length++] = parse(parameters);
    }
    advance();
    if (kind != CALL && expr->length != (kind == IF ? 3 : 2)) fail("wrong number of operands before");
    return expr;
}

static void parse_definition(void) {
    Names parameters = {.length = 0};
    expect("(");
    expect("def");
    size_t function = functions.length;
    add_name(&functions);
    expect("(");
    while (strcmp(token, ")")) {
        if (!token[0]) fail("unexpected end");
        add_name(&parameters);
    }
    advance();
    bodies[function] = parse(&parameters);
    expect(")");
    for (size_t i = 0; i < parameters.length; i++) free(parameters.names[i]);
}

static uint64_t evaluate(const Expr *expr, const uint64_t *arguments) {
    Expr **parts = expr->parts;
    switch (expr->kind) {
    case NUMBER: return expr->number;
    case ARGUMENT: return arguments[expr->number];
    case IF: return evaluate(evaluate(parts[0], arguments) ? parts[1] : parts[2], arguments);
    case ADD: return evaluate(parts[0], arguments) + evaluate(parts[1], arguments);
    case SUBTRACT: return evaluate(parts[0], arguments) - evaluate(parts[1], arguments);
    case MULTIPLY: return evaluate(parts[0], arguments) * evaluate(parts[1], arguments);
    case REMAINDER: return evaluate(parts[0], arguments) % evaluate(parts[1], arguments);
    case LESS: return evaluate(parts[0], arguments) < evaluate(parts[1], arguments);
    case CALL: {
        uint64_t values[expr->length + 1];
        for (size_t i = 0; i < expr->length; i++) values[i] = evaluate(parts[i], arguments);
        return evaluate(bodies[expr->number], values);
    }
    }
    return 0;
}

static void free_expr(Expr *expr) {
    for (size_t i = 0; i < expr->length; i++) free_expr(expr->parts[i]);
    free(expr->parts);
    free(expr);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: interpreter N < PROGRAM\n");
        return 2;
    }
    uint64_t n = strtoull(argv[1], NULL, 10);
    advance();
    while (token[0]) parse_definition();
    if (functions.length == 0) fail("no functions");
    printf("%" PRIu64 "\n", evaluate(bodies[functions.length - 1], &n));
    for (size_t i = 0; i < functions.length; i++) {
        free(functions.names[i]);
        free_expr(bodies[i]);
    }
    return 0;
}
