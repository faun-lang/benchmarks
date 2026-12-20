// CSV stats: print the mean and standard deviation of each column of weather readings.
#define _DEFAULT_SOURCE
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    char *name;
    double *values;
    size_t count, capacity;
} Column;

int main(void) {
    char *line = NULL, *rest;
    size_t length = 0, width = 0;
    if (getline(&line, &length, stdin) == -1) return 1;
    line[strcspn(line, "\n")] = '\0';
    rest = line;
    strsep(&rest, ",");
    strsep(&rest, ",");
    Column *columns = NULL;
    for (char *name; (name = strsep(&rest, ","));) {
        columns = realloc(columns, (width + 1) * sizeof *columns);
        columns[width++] = (Column){.name = strdup(name)};
    }

    while (getline(&line, &length, stdin) != -1) {
        line[strcspn(line, "\n")] = '\0';
        rest = line;
        strsep(&rest, ",");
        strsep(&rest, ",");
        for (size_t i = 0; i < width && rest; i++) {
            char *field = strsep(&rest, ",");
            if (!*field) continue;
            Column *column = &columns[i];
            if (column->count == column->capacity) {
                column->capacity = column->capacity ? column->capacity * 2 : 1024;
                column->values = realloc(column->values, column->capacity * sizeof *column->values);
            }
            column->values[column->count++] = strtod(field, NULL);
        }
    }
    free(line);

    for (size_t i = 0; i < width; i++) {
        Column *column = &columns[i];
        double sum = 0, squares = 0;
        for (size_t j = 0; j < column->count; j++) sum += column->values[j];
        double mean = sum / column->count;
        for (size_t j = 0; j < column->count; j++) squares += (column->values[j] - mean) * (column->values[j] - mean);
        printf("%s mean %.3f sd %.3f of %zu\n", column->name, mean, sqrt(squares / column->count), column->count);
        free(column->name);
        free(column->values);
    }
    free(columns);
}
