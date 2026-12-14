// Access log: find the pages that a web server sent the most for.
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <khash.h>

typedef struct {
    const char *path;
    uint64_t requests, bytes;
} Page;

KHASH_MAP_INIT_STR(pages, Page)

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

static void add(khash_t(pages) *pages, const Request *request) {
    int absent;
    khiter_t at = kh_put(pages, pages, request->path, &absent);
    if (absent) {
        char *path = strdup(request->path);
        kh_key(pages, at) = path;
        kh_value(pages, at) = (Page){.path = path};
    }
    kh_value(pages, at).requests++;
    kh_value(pages, at).bytes += request->bytes;
}

static int compare(const void *left, const void *right) {
    const Page *a = left, *b = right;
    if (a->bytes != b->bytes) return a->bytes < b->bytes ? 1 : -1;
    return strcmp(a->path, b->path);
}

int main(void) {
    khash_t(pages) *pages = kh_init(pages);
    size_t errors = 0, unreadable = 0, capacity = 0;
    char *line = NULL;
    while (getline(&line, &capacity, stdin) != -1) {
        Request request;
        if (!parse(line, &request)) {
            unreadable++;
            continue;
        }
        if (request.status >= 500) errors++;
        add(pages, &request);
    }
    free(line);

    size_t length = kh_size(pages), filled = 0;
    Page *busiest = malloc(length * sizeof *busiest), page;
    kh_foreach_value(pages, page, busiest[filled++] = page);
    qsort(busiest, length, sizeof *busiest, compare);
    printf("%zu pages, %zu errors, %zu unreadable lines\n", length, errors, unreadable);
    for (size_t i = 0; i < length && i < 10; i++)
        printf("%" PRIu64 "\t%" PRIu64 "\t%s\n", busiest[i].bytes, busiest[i].requests, busiest[i].path);

    for (size_t i = 0; i < length; i++) free((char *)busiest[i].path);
    free(busiest);
    kh_destroy(pages, pages);
    return 0;
}
