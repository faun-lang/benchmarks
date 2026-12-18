# Grep count

Counts the lines of standard input that hold `hot,`, as `grep -c 'hot,'` does, and prints the count. It measures reading a large input a line at a time and looking for a few bytes in each line.

The size is how many lines are read, 8,000,000 being about 100 MB. C reads each line with `getline` and looks with `strstr`. Faun folds over the lines of a `Reader`, and matches each line's bytes against the pattern.
