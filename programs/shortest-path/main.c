// Shortest path: count the steps across a maze of `#` walls and `.` floor.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// How many steps there are from `start` to `goal`, or -1. A place is its offset
// in the maze's text, and the one below it is `stride` further on.
static long walk(char *maze, size_t size, size_t stride, size_t start, size_t goal) {
    // Places are reached in order of how far they are, each of them once.
    size_t *reached = malloc(size * sizeof *reached), length = 1, at = 0;
    long steps = 0;
    reached[0] = start;
    maze[start] = '#';
    while (at < length) {
        for (size_t end = length; at < end; at++) {
            size_t place = reached[at];
            if (place == goal) {
                free(reached);
                return steps;
            }
            size_t around[4] = {place - 1, place + 1, place - stride, place + stride};
            for (int i = 0; i < 4; i++) {
                if (maze[around[i]] == '.') {
                    maze[around[i]] = '#';
                    reached[length++] = around[i];
                }
            }
        }
        steps++;
    }
    free(reached);
    return -1;
}

int main(void) {
    size_t size = 0, capacity = 65536, read;
    char *maze = malloc(capacity);
    while ((read = fread(maze + size, 1, capacity - size, stdin)) > 0)
        if ((size += read) == capacity) maze = realloc(maze, capacity *= 2);
    // The edges are wall, so the corners to walk between are one place in.
    char *end = memchr(maze, '\n', size);
    if (!end) return 1;
    size_t stride = end - maze + 1;
    long steps = walk(maze, size, stride, stride + 1, size - stride - 3);
    if (steps < 0) puts("no way through");
    else printf("%ld steps\n", steps);
    free(maze);
    return 0;
}
