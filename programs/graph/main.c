// Graph: add random edges to a graph one at a time, then search it breadth first from a few vertices.
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>

#define EDGES_PER_VERTEX 4
#define SOURCES 4

typedef struct {
    uint32_t *to;
    size_t length, capacity;
} Neighbours;

static uint64_t seed;

// SplitMix64.
static uint64_t random_number(void) {
    uint64_t z = seed += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static void add(Neighbours *neighbours, uint32_t to) {
    if (neighbours->length == neighbours->capacity) {
        neighbours->capacity = neighbours->capacity ? 2 * neighbours->capacity : 4;
        neighbours->to = realloc(neighbours->to, neighbours->capacity * sizeof *neighbours->to);
    }
    neighbours->to[neighbours->length++] = to;
}

int main(int argc, char **argv) {
    uint32_t n = argc > 1 ? strtoul(argv[1], NULL, 10) : 1000;
    Neighbours *graph = calloc(n, sizeof *graph);
    for (size_t i = 0; i < (size_t)n * EDGES_PER_VERTEX; i++) {
        uint32_t a = random_number() % n;
        uint32_t b = random_number() % n;
        add(&graph[a], b);
        add(&graph[b], a);
    }

    int32_t *distances = malloc(n * sizeof *distances);
    uint32_t *queue = malloc(n * sizeof *queue);
    for (int s = 0; s < SOURCES; s++) {
        uint32_t source = random_number() % n;
        for (uint32_t v = 0; v < n; v++) distances[v] = -1;
        distances[source] = 0;
        queue[0] = source;
        size_t head = 0, tail = 1;
        uint64_t total = 0;
        while (head < tail) {
            uint32_t vertex = queue[head++];
            total += distances[vertex];
            for (size_t k = 0; k < graph[vertex].length; k++) {
                uint32_t next = graph[vertex].to[k];
                if (distances[next] < 0) {
                    distances[next] = distances[vertex] + 1;
                    queue[tail++] = next;
                }
            }
        }
        printf("%zu %" PRIu64 "\n", tail, total);
    }

    for (uint32_t v = 0; v < n; v++) free(graph[v].to);
    free(graph);
    free(distances);
    free(queue);
}
