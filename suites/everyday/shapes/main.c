// Shapes: add up the areas of the shapes described, a line each.
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    enum { SQUARE, RECTANGLE, TRIANGLE } kind;
    uint64_t width, height;
} Shape;

static bool parse(const char *line, Shape *shape) {
    char name[16], extra;
    int read = sscanf(line, "%15s %" SCNu64 " %" SCNu64 " %c", name, &shape->width, &shape->height, &extra);
    if (read == 2 && !strcmp(name, "square")) {
        shape->kind = SQUARE;
    } else if (read == 3 && !strcmp(name, "rectangle")) {
        shape->kind = RECTANGLE;
    } else if (read == 3 && !strcmp(name, "triangle")) {
        shape->kind = TRIANGLE;
    } else {
        return false;
    }
    return true;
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
