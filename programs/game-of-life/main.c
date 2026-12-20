// Game of Life: run a pattern for some generations, and print the last.
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// The cells are a row after another.
typedef struct {
    size_t width, height;
    bool *cells;
} Grid;

// Whether there is life at a place, which may be past an edge.
static bool is_alive(const Grid *grid, size_t x, size_t y) {
    return grid->cells[y % grid->height * grid->width + x % grid->width];
}

static int neighbours(const Grid *grid, size_t x, size_t y) {
    size_t left = x + grid->width - 1, above = y + grid->height - 1;
    int count = 0;
    for (size_t dy = 0; dy < 3; dy++)
        for (size_t dx = 0; dx < 3; dx++)
            if (dx != 1 || dy != 1) count += is_alive(grid, left + dx, above + dy);
    return count;
}

static void step(const Grid *grid, bool *next) {
    for (size_t y = 0; y < grid->height; y++) {
        for (size_t x = 0; x < grid->width; x++) {
            int count = neighbours(grid, x, y);
            next[y * grid->width + x] = count == 3 || (count == 2 && is_alive(grid, x, y));
        }
    }
}

static Grid read_grid(void) {
    Grid grid = {0};
    char *line = NULL;
    size_t capacity = 0;
    while (getline(&line, &capacity, stdin) != -1) {
        grid.width = strcspn(line, "\n");
        grid.cells = realloc(grid.cells, (grid.height + 1) * grid.width);
        for (size_t x = 0; x < grid.width; x++)
            grid.cells[grid.height * grid.width + x] = line[x] == '#';
        grid.height++;
    }
    free(line);
    return grid;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: game-of-life GENERATIONS < PATTERN\n");
        return 2;
    }
    Grid grid = read_grid();
    bool *next = malloc(grid.width * grid.height);
    for (unsigned long left = strtoul(argv[1], NULL, 10); left > 0; left--) {
        step(&grid, next);
        bool *last = grid.cells;
        grid.cells = next;
        next = last;
    }
    for (size_t y = 0; y < grid.height; y++) {
        for (size_t x = 0; x < grid.width; x++) putchar(is_alive(&grid, x, y) ? '#' : '.');
        putchar('\n');
    }
    free(grid.cells);
    free(next);
    return 0;
}
