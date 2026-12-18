# Column sum

Adds up the number after the first comma of each line of standard input, as `awk -F, '{s += $2} END {print s}'` does, and prints the sum. It measures reading a large input a line at a time and parsing a number from each.

The size is how many lines are read, 80,000,000 being about 1 GB. C reads each line with `getline` and parses with `strtoull`. Faun folds over the lines of a `Reader`, and parses with `Nat.from_utf8`.
