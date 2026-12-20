# Towers

Solves the towers of Hanoi again and again. Each of the three piles is a stack of disks linked one to the next, and a move takes the top disk off one pile and puts it on another, checking that it is smaller than the disk it lands on. It measures small linked nodes taken apart and put back together, and deep recursion. After Are We Fast Yet's [Towers](https://github.com/smarr/are-we-fast-yet/blob/master/benchmarks/C%2B%2B/src/towers.h).

The argument is the number of runs. Run `r`, counting from zero, builds a tower of 13 disks of sizes `r` to `r + 12`, the smallest on top, moves it from the first pile to the second by way of the third, and takes the disks off again. The program prints the number of moves and the sum of the sizes of the disks taken off.

C, C++, Rust, Go and Zig allocate each disk on its own and free it when the run ends: with `malloc`, in a `std::unique_ptr`, in a `Box`, with `&disk{}` and from Zig's general allocator. Goose keeps a run's disks in an array of their own. In Faun the piles never change: a move takes a pile apart and builds a new one, and a disk put on a smaller one is an `Err`.
