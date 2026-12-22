// Access log: find the pages that a web server sent the most for.
#include <ctype.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    char *path; // NULL in an empty slot
    uint64_t requests, bytes;
} Page;

typedef struct {
    const char *path;
    uint64_t status, bytes;
} Request;

static bool number(const char *text, uint64_t *number) {
    char *end;
    *number = strtoull(text, &end, 10);
    return isdigit((unsigned char)*text) && !*end;
}

// The line is cut into words where it lies.
// A line such as `203.0.113.7 - - [06/Dec/2026:10:15:32 +0000] "GET / HTTP/1.1" 200 512`.
static bool parse(char *line, Request *request) {
    char *open = strchr(line, '"'), *close = open ? strchr(open + 1, '"') : NULL;
    if (!close || strchr(close + 1, '"')) return false;
    *close = '\0';
    char *words = open + 1, *result = close + 1;
    strsep(&words, " ");
    request->path = strsep(&words, " ");
    if (!words || strchr(words, ' ')) return false;

    result += strspn(result, " ");
    result[strcspn(result, "\n")] = '\0';
    char *status = strsep(&result, " ");
    if (!result || !number(status, &request->status)) return false;
    request->bytes = 0;
    return !strcmp(result, "-") || number(result, &request->bytes);
}

// C has no hash map, so the pages are kept in one of the program's own: open
// addressing with linear probing, doubled when half full.
static Page *pages;
static size_t capacity, count;

static uint64_t hash(const char *key) {
    uint64_t h = 14695981039346656037u;
    for (; *key; key++) h = (h ^ (unsigned char)*key) * 1099511628211u;
    return h;
}

static Page *slot(Page *slots, size_t capacity, const char *path) {
    size_t at = hash(path) & (capacity - 1);
    while (slots[at].path && strcmp(slots[at].path, path)) at = (at + 1) & (capacity - 1);
    return &slots[at];
}

static void grow(void) {
    size_t larger = capacity ? capacity * 2 : 64;
    Page *slots = calloc(larger, sizeof *slots);
    for (size_t i = 0; i < capacity; i++)
        if (pages[i].path) *slot(slots, larger, pages[i].path) = pages[i];
    free(pages);
    pages = slots;
    capacity = larger;
}

static Page *find(const char *path) {
    if (2 * (count + 1) > capacity) grow();
    Page *page = slot(pages, capacity, path);
    if (!page->path) {
        page->path = strdup(path);
        count++;
    }
    return page;
}

// The most bytes first, and by path where as many.
static int busier(const void *left, const void *right) {
    const Page *a = left, *b = right;
    if (a->bytes != b->bytes) return a->bytes < b->bytes ? 1 : -1;
    return strcmp(a->path, b->path);
}

int main(void) {
    size_t errors = 0, unreadable = 0, length = 0;
    char *line = NULL;
    while (getline(&line, &length, stdin) != -1) {
        Request request;
        if (!parse(line, &request)) {
            unreadable++;
            continue;
        }
        if (request.status >= 500) errors++;
        Page *page = find(request.path);
        page->requests++;
        page->bytes += request.bytes;
    }
    free(line);

    // The pages, moved to the front of the table, in order.
    size_t filled = 0;
    for (size_t i = 0; i < capacity; i++)
        if (pages[i].path) pages[filled++] = pages[i];
    qsort(pages, count, sizeof *pages, busier);
    printf("%zu pages, %zu errors, %zu unreadable lines\n", count, errors, unreadable);
    for (size_t i = 0; i < count && i < 10; i++)
        printf("%" PRIu64 "\t%" PRIu64 "\t%s\n", pages[i].bytes, pages[i].requests, pages[i].path);
    for (size_t i = 0; i < count; i++) free(pages[i].path);
    free(pages);
}
