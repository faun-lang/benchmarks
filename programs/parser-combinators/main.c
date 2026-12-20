// Parser combinators: work out lines of arithmetic with a parser built from combinators.
#define _DEFAULT_SOURCE
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    const char *start;
    size_t length;
} Text;

typedef int64_t Operation(int64_t, int64_t);

// What a parser yields. C has no generics, so one type holds every kind of
// result, and each parser fills the fields it has.
typedef struct {
    int64_t number;
    Text text;
    Operation *operation;
} Value;

typedef struct {
    Text name;
    int64_t value;
} Binding;

typedef struct {
    const char *text;
    size_t at, length;
    Binding *bindings;
    size_t bound, capacity;
} Input;

typedef struct {
    size_t at, bound;
} Mark;

static Mark mark(const Input *input) { return (Mark){input->at, input->bound}; }

static void reset(Input *input, Mark mark) {
    input->at = mark.at;
    input->bound = mark.bound;
}

static void skip_spaces(Input *input) {
    while (input->at < input->length && input->text[input->at] == ' ') input->at++;
}

// A parser is a closure made by hand: the function that runs it, and what
// the combinator that made it was given.
typedef struct Parser Parser;
struct Parser {
    bool (*run)(const Parser *self, Input *input, Value *value);
    const Parser *first, *second;
    const char *word;
    bool (*test)(char);
    Value (*map)(Value);
    Value (*join)(Value, Value);
};

static Parser *parser(Parser fields) {
    Parser *made = malloc(sizeof *made);
    *made = fields;
    return made;
}

static bool run_token(const Parser *self, Input *input, Value *value) {
    skip_spaces(input);
    size_t length = strlen(self->word);
    if (input->length - input->at < length || memcmp(input->text + input->at, self->word, length)) return false;
    value->text = (Text){input->text + input->at, length};
    input->at += length;
    return true;
}

static Parser *token(const char *word) { return parser((Parser){.run = run_token, .word = word}); }

static bool run_span(const Parser *self, Input *input, Value *value) {
    skip_spaces(input);
    size_t start = input->at;
    while (input->at < input->length && self->test(input->text[input->at])) input->at++;
    value->text = (Text){input->text + start, input->at - start};
    return input->at > start;
}

static bool is_digit(char c) { return c >= '0' && c <= '9'; }
static bool is_letter(char c) { return c >= 'a' && c <= 'z'; }

static bool run_number(const Parser *self, Input *input, Value *value) {
    if (!run_span(self, input, value)) return false;
    // The digits end before the line does, so `strtoll` stops after them.
    value->number = strtoll(value->text.start, NULL, 10);
    return true;
}

static Parser *number(void) { return parser((Parser){.run = run_number, .test = is_digit}); }
static Parser *name(void) { return parser((Parser){.run = run_span, .test = is_letter}); }

static bool run_left(const Parser *self, Input *input, Value *value) {
    Value ignored;
    return self->first->run(self->first, input, value) && self->second->run(self->second, input, &ignored);
}

static bool run_right(const Parser *self, Input *input, Value *value) {
    Value ignored;
    return self->first->run(self->first, input, &ignored) && self->second->run(self->second, input, value);
}

static bool run_pair(const Parser *self, Input *input, Value *value) {
    Value first, second;
    if (!self->first->run(self->first, input, &first) || !self->second->run(self->second, input, &second)) return false;
    *value = self->join(first, second);
    return true;
}

// One parser then another, keeping the first's result, the second's, or
// both joined by `join`.
static Parser *left(Parser *first, Parser *second) {
    return parser((Parser){.run = run_left, .first = first, .second = second});
}
static Parser *right(Parser *first, Parser *second) {
    return parser((Parser){.run = run_right, .first = first, .second = second});
}
static Parser *pair(Parser *first, Parser *second, Value (*join)(Value, Value)) {
    return parser((Parser){.run = run_pair, .first = first, .second = second, .join = join});
}

static bool run_choice(const Parser *self, Input *input, Value *value) {
    Mark start = mark(input);
    if (self->first->run(self->first, input, value)) return true;
    reset(input, start);
    return self->second->run(self->second, input, value);
}

static Parser *choice(Parser *first, Parser *second) {
    return parser((Parser){.run = run_choice, .first = first, .second = second});
}

// Yields how many times the parser matched, since C has no list to keep
// their results in.
static bool run_many(const Parser *self, Input *input, Value *value) {
    Value each;
    Mark start = mark(input);
    for (value->number = 0; self->first->run(self->first, input, &each); value->number++) start = mark(input);
    reset(input, start);
    return true;
}

static Parser *many(Parser *repeated) { return parser((Parser){.run = run_many, .first = repeated}); }

static bool run_map(const Parser *self, Input *input, Value *value) {
    if (!self->first->run(self->first, input, value)) return false;
    *value = self->map(*value);
    return true;
}

static Parser *map(Parser *mapped, Value (*function)(Value)) {
    return parser((Parser){.run = run_map, .first = mapped, .map = function});
}

static bool run_chain(const Parser *self, Input *input, Value *value) {
    if (!self->first->run(self->first, input, value)) return false;
    Value operator, operand;
    Mark start = mark(input);
    while (self->second->run(self->second, input, &operator) && self->first->run(self->first, input, &operand)) {
        value->number = operator.operation(value->number, operand.number);
        start = mark(input);
    }
    reset(input, start);
    return true;
}

// One or more operands with an operator between each two, worked out from
// the left, as Parsec's `chainl1`.
static Parser *chain(Parser *operand, Parser *operator) {
    return parser((Parser){.run = run_chain, .first = operand, .second = operator});
}

static bool run_lookup(const Parser *self, Input *input, Value *value) {
    if (!self->first->run(self->first, input, value)) return false;
    for (size_t i = input->bound; i-- > 0;) {
        Binding binding = input->bindings[i];
        if (binding.name.length == value->text.length && !memcmp(binding.name.start, value->text.start, binding.name.length)) {
            value->number = binding.value;
            return true;
        }
    }
    return false;
}

// The value bound to the name `name` parses.
static Parser *lookup(Parser *name) { return parser((Parser){.run = run_lookup, .first = name}); }

static bool run_bind(const Parser *self, Input *input, Value *value) {
    if (!self->first->run(self->first, input, value)) return false;
    if (input->bound == input->capacity) {
        input->capacity = input->capacity ? input->capacity * 2 : 8;
        input->bindings = realloc(input->bindings, input->capacity * sizeof *input->bindings);
    }
    input->bindings[input->bound++] = (Binding){value->text, value->number};
    return true;
}

// Binds the name `named` parses to its value, for what follows.
static Parser *bind(Parser *named) { return parser((Parser){.run = run_bind, .first = named}); }

static bool run_end(const Parser *self, Input *input, Value *value) {
    (void)self, (void)value;
    skip_spaces(input);
    return input->at == input->length;
}

static int64_t add(int64_t a, int64_t b) { return (int64_t)((uint64_t)a + (uint64_t)b); }
static int64_t subtract(int64_t a, int64_t b) { return (int64_t)((uint64_t)a - (uint64_t)b); }
static int64_t multiply(int64_t a, int64_t b) { return (int64_t)((uint64_t)a * (uint64_t)b); }

static Value adding(Value plus) { return (Value){.operation = add}; }
static Value subtracting(Value minus) { return (Value){.operation = subtract}; }
static Value multiplying(Value times) { return (Value){.operation = multiply}; }
static Value named(Value name, Value value) { return (Value){.text = name.text, .number = value.number}; }

int main(void) {
    // Filled in below, once the parsers that use it are made.
    Parser *expression = parser((Parser){0});
    Parser *factor = choice(number(), choice(lookup(name()), right(token("("), left(expression, token(")")))));
    Parser *term = chain(factor, map(token("*"), multiplying));
    *expression = *chain(term, choice(map(token("+"), adding), map(token("-"), subtracting)));
    Parser *definition = bind(left(pair(right(token("let"), name()), right(token("="), expression), named), token(";")));
    Parser *line = right(many(definition), left(expression, parser((Parser){.run = run_end})));

    char *text = NULL;
    size_t size = 0;
    ssize_t length;
    Input input = {0};
    int64_t lines = 0, wrong = 0, total = 0;
    while ((length = getline(&text, &size, stdin)) != -1) {
        if (length > 0 && text[length - 1] == '\n') length--;
        input.text = text;
        input.length = length;
        input.at = input.bound = 0;
        Value value;
        lines++;
        if (line->run(line, &input, &value)) total = add(total, value.number);
        else wrong++;
    }
    free(text);
    free(input.bindings);
    printf("lines %" PRId64 "\nwrong %" PRId64 "\ntotal %" PRId64 "\n", lines, wrong, total);
}
