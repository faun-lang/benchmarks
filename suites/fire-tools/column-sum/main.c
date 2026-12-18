// Column sum: the sum of the second comma-separated field of each line of
// standard input, as `awk -F, '{s += $2} END {print s}'`.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main(void) {
    char *line = NULL;
    size_t room = 0;
    unsigned long long sum = 0;
    while (getline(&line, &room, stdin) != -1) {
        char *comma = strchr(line, ',');
        if (comma) sum += strtoull(comma + 1, NULL, 10);
    }
    if (ferror(stdin)) return 1;
    printf("%llu\n", sum);
    free(line);
    return 0;
}
