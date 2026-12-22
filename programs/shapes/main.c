// Shapes: add up the areas of the shapes described, a line each.
#include <ctype.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    enum { SQUARE, RECTANGLE, TRIANGLE } kind;
    uint64_t width, height;
} Shape;

static bool number(const char *text, uint64_t *number) {
    char *end;
    *number = strtoull(text, &end, 10);
    return isdigit((unsigned char)*text) && !*end;
}

// The line is cut into words where it lies.
static bool parse(char *line, Shape *shape) {
    char *words[3], *word;
    size_t length = 0;
    line[strcspn(line, "\n")] = '\0';
    while ((word = strsep(&line, " "))) {
        if (length == 3) return false;
        words[length++] = word;
    }
    if (length == 2 && !strcmp(words[0], "square")) {
        shape->kind = SQUARE;
        return number(words[1], &shape->width);
    }
    if (length != 3) return false;
    if (!strcmp(words[0], "rectangle")) shape->kind = RECTANGLE;
    else if (!strcmp(words[0], "triangle")) shape->kind = TRIANGLE;
    else return false;
    return number(words[1], &shape->width) && number(words[2], &shape->height);
}

static uint64_t area(const Shape *shape) {
    switch (shape->kind) {
    case SQUARE: return shape->width * shape->width;
    case RECTANGLE: return shape->width * shape->height;
    case TRIANGLE: return shape->width * shape->height / 2;
    }
    return 0;
}

int main(void) {
    uint64_t total = 0, bad = 0;
    char *line = NULL;
    size_t capacity = 0;
    while (getline(&line, &capacity, stdin) != -1) {
        Shape shape;
        if (parse(line, &shape)) total += area(&shape);
        else bad++;
    }
    free(line);
    printf("total area %" PRIu64 "\nbad lines %" PRIu64 "\n", total, bad);
    return 0;
}
