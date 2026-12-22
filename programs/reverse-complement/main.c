// Reverse-complement: write each DNA record as its strand's other half, back to front.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static char complement[256];

static void fill_complement(void) {
    const char *codes = "ACGTUMRWSYKVHDBN", *others = "TGCAAKYWSRMBDHVN";
    for (int i = 0; i < 256; i++) complement[i] = i;
    for (int i = 0; codes[i]; i++) {
        complement[(unsigned char)codes[i]] = others[i];
        complement[codes[i] - 'A' + 'a'] = others[i];
    }
}

static void print_reversed(const char *bases, size_t length) {
    char *reversed = malloc(length + 1);
    for (size_t i = 0; i < length; i++) reversed[i] = complement[(unsigned char)bases[length - 1 - i]];
    for (size_t i = 0; i < length; i += 60) {
        fwrite(reversed + i, 1, length - i < 60 ? length - i : 60, stdout);
        putchar('\n');
    }
    free(reversed);
}

int main(void) {
    fill_complement();
    char *line = NULL, *bases = NULL;
    size_t line_capacity = 0, length = 0, capacity = 0;
    ssize_t read;
    while ((read = getline(&line, &line_capacity, stdin)) != -1) {
        if (line[0] == '>') {
            print_reversed(bases, length);
            length = 0;
            fputs(line, stdout);
            continue;
        }
        if (line[read - 1] == '\n') read--;
        if (length + read > capacity) {
            capacity = 2 * (length + read);
            bases = realloc(bases, capacity);
        }
        memcpy(bases + length, line, read);
        length += read;
    }
    print_reversed(bases, length);
    free(bases);
    free(line);
}
