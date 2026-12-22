// Nqueens: count the ways to place n queens on an n by n board, a row at a time.
#include <stdio.h>
#include <stdlib.h>

// A placement: the column of the queen in each row so far, the latest first.
typedef struct Queen {
    int column;
    struct Queen *before;
} Queen;

// The placements of a row, in a growing array.
typedef struct {
    Queen **items;
    size_t length, capacity;
} Placements;

static int safe(int column, const Queen *queen) {
    for (int rows = 1; queen; queen = queen->before, rows++) {
        if (column == queen->column || column == queen->column + rows ||
            column == queen->column - rows)
            return 0;
    }
    return 1;
}

static Placements extend(int size, const Placements *placements) {
    Placements extended = {0};
    for (size_t i = 0; i < placements->length; i++) {
        for (int column = 0; column < size; column++) {
            if (!safe(column, placements->items[i])) continue;
            Queen *queen = malloc(sizeof *queen);
            queen->column = column;
            queen->before = placements->items[i];
            if (extended.length == extended.capacity) {
                extended.capacity = extended.capacity ? extended.capacity * 2 : 4;
                extended.items = realloc(extended.items, extended.capacity * sizeof *extended.items);
            }
            extended.items[extended.length++] = queen;
        }
    }
    return extended;
}

// Placements share their queens, so no queen is freed before the program ends.
int main(int argc, char **argv) {
    int size = argc > 1 ? atoi(argv[1]) : 8;
    Placements placements = {calloc(1, sizeof(Queen *)), 1, 1};
    for (int row = 0; row < size; row++) {
        Placements extended = extend(size, &placements);
        free(placements.items);
        placements = extended;
    }
    printf("%zu\n", placements.length);
    free(placements.items);
}
