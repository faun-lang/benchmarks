# Towers

Builds a tower of 14 disks and moves the top 13 to another pile by the towers of Hanoi, checking that it took 8191 moves. Each pile is a linked stack of disks, and each move takes a disk off one and puts it on another, refusing a larger disk on a smaller. It measures small linked nodes taken apart and put together again, from Are We Fast Yet's [Towers](https://github.com/smarr/are-we-fast-yet/blob/master/benchmarks/C%2B%2B/src/towers.h).

The argument is the number of runs, AWFY's inner iterations. Run `r`, counting from zero, builds the tower on pile 0 with disk sizes `r + 13` down to `r` and moves the top 13 to pile 1. The sizes change every run, but their order stays the same. Rotating the piles alone would repeat the same three inputs. The program prints `ok` and the sum of the moves.

`main.c` calls `malloc` for each disk and relinks it on each move, `main.rs` moves `Box`es and `main.go` pointers. `main.zig` allocates each disk from its general allocator and relinks it on each move, as C does. In Faun a pile is a sum, `Disk(size, rest)`, and a move takes one apart and builds another; the three piles are a list updated with `swap` and `put`, and a refused move is an `Err`. In Goose each run's disks are pushed into an array of their own, and a pile links them by reference.
