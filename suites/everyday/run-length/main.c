// Run-length encoding: write each run of a letter as the letter and a count.
#include <stdio.h>
#include <stdlib.h>

static void print_encoded(const char *text) {
    while (*text && *text != '\n') {
        size_t run = 1;
        while (text[run] == *text) run++;
        printf("%c%zu", *text, run);
        text += run;
    }
    putchar('\n');
}

int main(void) {
    char *line = NULL;
    size_t capacity = 0;
    while (getline(&line, &capacity, stdin) != -1) print_encoded(line);
    free(line);
    return 0;
}
