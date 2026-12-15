# Towers

Builds a tower of 14 disks and moves the top 13 to another pile by the towers of Hanoi, checking that it took 8191 moves. Each pile is a linked stack of disks, and each move takes a disk off one and puts it on another, refusing a larger disk on a smaller. It measures small linked nodes taken apart and put together again, from Are We Fast Yet's [Towers](https://github.com/smarr/are-we-fast-yet/blob/master/benchmarks/C%2B%2B/src/towers.h).

The size is how many times it runs, AWFY's inner iterations; the program prints `ok` and the sum of the moves. `main.c` calls `malloc` for each disk and relinks it on each move, `main.rs` moves `Box`es and `main.go` pointers. In Faun a pile is a sum, `Disk(size, rest)`, and a move takes one apart and builds another; the three piles are a list updated with `swap` and `put`, and a refused move is an `Err`. In Goose each run's disks are pushed into an array of their own, and a pile links them by reference.
