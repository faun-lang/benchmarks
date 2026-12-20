// Dijkstra: find the shortest paths from one node through a random graph with a binary heap.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define DEGREE 6

typedef struct {
    uint32_t to, weight;
} Edge;

typedef struct {
    uint64_t distance;
    uint32_t node;
} Entry;

static uint64_t seed;

static uint32_t random_number(void) {
    seed = seed * 6364136223846793005u + 1442695040888963407u;
    return seed >> 32;
}

static Entry *heap;
static size_t heap_size, heap_capacity;

static void push(uint64_t distance, uint32_t node) {
    if (heap_size == heap_capacity) {
        heap_capacity = heap_capacity ? 2 * heap_capacity : 1024;
        heap = realloc(heap, heap_capacity * sizeof *heap);
    }
    size_t i = heap_size++;
    while (i > 0 && heap[(i - 1) / 2].distance > distance) {
        heap[i] = heap[(i - 1) / 2];
        i = (i - 1) / 2;
    }
    heap[i] = (Entry){distance, node};
}

static Entry pop(void) {
    Entry top = heap[0], last = heap[--heap_size];
    size_t i = 0, child;
    while ((child = 2 * i + 1) < heap_size) {
        if (child + 1 < heap_size && heap[child + 1].distance < heap[child].distance) child++;
        if (last.distance <= heap[child].distance) break;
        heap[i] = heap[child];
        i = child;
    }
    heap[i] = last;
    return top;
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    Edge *edges = malloc(n * DEGREE * sizeof *edges);
    for (size_t u = 0; u < n; u++) {
        for (size_t k = 0; k < DEGREE; k++) {
            Edge *edge = &edges[u * DEGREE + k];
            edge->to = k == 0 ? (u + 1) % n : random_number() % n;
            edge->weight = random_number() % 1000 + 1;
        }
    }

    uint64_t *distances = malloc(n * sizeof *distances);
    for (size_t u = 0; u < n; u++) distances[u] = UINT64_MAX;
    distances[0] = 0;
    push(0, 0);
    while (heap_size > 0) {
        Entry nearest = pop();
        // A node is pushed again each time a shorter path to it is found.
        if (nearest.distance > distances[nearest.node]) continue;
        for (size_t k = 0; k < DEGREE; k++) {
            Edge edge = edges[nearest.node * DEGREE + k];
            uint64_t distance = nearest.distance + edge.weight;
            if (distance < distances[edge.to]) {
                distances[edge.to] = distance;
                push(distance, edge.to);
            }
        }
    }

    uint64_t sum = 0, largest = 0;
    for (size_t u = 0; u < n; u++) {
        sum += distances[u];
        if (distances[u] > largest) largest = distances[u];
    }
    printf("%llu %llu\n", (unsigned long long)sum, (unsigned long long)largest);
    free(heap);
    free(distances);
    free(edges);
}
