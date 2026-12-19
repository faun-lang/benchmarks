// Nqueens: count the ways to place n queens on an n by n board, a row at a time.
#include <stdio.h>
#include <stdlib.h>

// A placement: the column of the queen in each row so far, the latest first.
typedef struct Queen {
    int column;
    struct Queen *before;
} Queen;

typedef struct Placements {
    Queen *placement;
    struct Placements *next;
} Placements;

static int safe(int column, const Queen *queen) {
    for (int rows = 1; queen; queen = queen->before, rows++) {
        if (column == queen->column || column == queen->column + rows ||
            column == queen->column - rows)
            return 0;
    }
    return 1;
}

static Placements *extend(int size, Placements *placements) {
    Placements *extended = NULL;
    for (; placements; placements = placements->next) {
        for (int column = 0; column < size; column++) {
            if (!safe(column, placements->placement)) continue;
            Queen *queen = malloc(sizeof *queen);
            queen->column = column;
            queen->before = placements->placement;
            Placements *cell = malloc(sizeof *cell);
            cell->placement = queen;
            cell->next = extended;
            extended = cell;
        }
    }
    return extended;
}

// Placements share their queens, so nothing is freed before the program ends.
int main(int argc, char **argv) {
    int size = argc > 1 ? atoi(argv[1]) : 8;
    Placements *placements = &(Placements){NULL, NULL};
    for (int row = 0; row < size; row++) placements = extend(size, placements);
    long count = 0;
    for (; placements; placements = placements->next) count++;
    printf("%ld\n", count);
}
