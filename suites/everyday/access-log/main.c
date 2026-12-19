// Access log: find the pages that a web server sent the most for.
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    char *path; // NULL in an empty slot
    uint64_t requests, bytes;
} Page;

// C has no hash map, so the pages are kept in one of the program's own: open
// addressing with linear probing, by FNV-1a, doubled when half full.
typedef struct {
    Page *slots;
    size_t capacity, size;
} Pages;

typedef struct {
    char path[256];
    unsigned status;
    uint64_t bytes;
} Request;

// A line such as `203.0.113.7 - - [06/Dec/2026:10:15:32 +0000] "GET / HTTP/1.1" 200 512`.
static bool parse(const char *line, Request *request) {
    char bytes[24], extra;
    int read = sscanf(line, "%*[^\"]\"%*[^ \"] %255[^ \"] %*[^ \"]\" %u %23s %c", request->path,
                      &request->status, bytes, &extra);
    if (read != 3) return false;
    char *end = bytes;
    request->bytes = strtoull(bytes, &end, 10);
    return !strcmp(bytes, "-") || (end != bytes && !*end);
}

static uint64_t hash(const char *key) {
    uint64_t h = 14695981039346656037u;
    for (; *key; key++) h = (h ^ (unsigned char)*key) * 1099511628211u;
    return h;
}

// The slot that holds `path`, or the empty one where it would go.
static Page *slot(Page *slots, size_t capacity, const char *path) {
    size_t at = hash(path) & (capacity - 1);
    while (slots[at].path && strcmp(slots[at].path, path)) at = (at + 1) & (capacity - 1);
    return &slots[at];
}

static void grow(Pages *pages) {
    size_t capacity = pages->capacity ? pages->capacity * 2 : 64;
    Page *slots = calloc(capacity, sizeof *slots);
    for (size_t i = 0; i < pages->capacity; i++)
        if (pages->slots[i].path) *slot(slots, capacity, pages->slots[i].path) = pages->slots[i];
    free(pages->slots);
    pages->slots = slots;
    pages->capacity = capacity;
}

static void add(Pages *pages, const Request *request) {
    if (2 * (pages->size + 1) > pages->capacity) grow(pages);
    Page *page = slot(pages->slots, pages->capacity, request->path);
    if (!page->path) {
        page->path = strdup(request->path);
        pages->size++;
    }
    page->requests++;
    page->bytes += request->bytes;
}

static int compare(const void *left, const void *right) {
    const Page *a = left, *b = right;
    if (a->bytes != b->bytes) return a->bytes < b->bytes ? 1 : -1;
    return strcmp(a->path, b->path);
}

int main(void) {
    Pages pages = {0};
    size_t errors = 0, unreadable = 0, capacity = 0;
    char *line = NULL;
    while (getline(&line, &capacity, stdin) != -1) {
        Request request;
        if (!parse(line, &request)) {
            unreadable++;
            continue;
        }
        if (request.status >= 500) errors++;
        add(&pages, &request);
    }
    free(line);

    // The pages, moved to the front of the slots, in order.
    size_t length = pages.size, filled = 0;
    Page *busiest = pages.slots;
    for (size_t i = 0; i < pages.capacity; i++)
        if (busiest[i].path) busiest[filled++] = busiest[i];
    qsort(busiest, length, sizeof *busiest, compare);
    printf("%zu pages, %zu errors, %zu unreadable lines\n", length, errors, unreadable);
    for (size_t i = 0; i < length && i < 10; i++)
        printf("%" PRIu64 "\t%" PRIu64 "\t%s\n", busiest[i].bytes, busiest[i].requests, busiest[i].path);

    for (size_t i = 0; i < length; i++) free(busiest[i].path);
    free(busiest);
    return 0;
}
