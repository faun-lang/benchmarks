// Edit distance: how many letters to change to turn one word into another.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static size_t min(size_t a, size_t b) {
    return a < b ? a : b;
}

static size_t distance(const char *from, const char *to) {
    // How far the letters of `from` so far are from each beginning of `to`.
    size_t length = strlen(to), row[length + 1];
    for (size_t i = 0; i <= length; i++) row[i] = i;
    for (; *from; from++) {
        size_t corner = row[0]++;
        for (size_t i = 0; i < length; i++) {
            size_t change = corner + (*from != to[i]);
            corner = row[i + 1];
            row[i + 1] = min(change, min(row[i], corner) + 1);
        }
    }
    return row[length];
}

int main(void) {
    char *line = NULL;
    size_t capacity = 0;
    while (getline(&line, &capacity, stdin) != -1) {
        char *from = strtok(line, " \n"), *to = strtok(NULL, " \n");
        if (to) printf("%s %s %zu\n", from, to, distance(from, to));
        else puts("not two words");
    }
    free(line);
    return 0;
}
