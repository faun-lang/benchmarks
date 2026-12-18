// Grep count: how many lines of standard input hold `hot,`, as `grep -c`.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main(void) {
    char *line = NULL;
    size_t room = 0;
    unsigned long long count = 0;
    while (getline(&line, &room, stdin) != -1)
        if (strstr(line, "hot,")) count++;
    if (ferror(stdin)) return 1;
    printf("%llu\n", count);
    free(line);
    return 0;
}
