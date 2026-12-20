# Fannkuch-redux

Goes through every permutation of a short list and, for each, counts how many times its front must be reversed until 0 comes first. It measures small arrays changed in place, again and again. After the benchmarks game's [fannkuch-redux](https://benchmarksgame-team.pages.debian.net/benchmarksgame/description/fannkuchredux.html).

The argument is the length `n` of the list. The permutations of 0 to `n - 1` start from 0, 1, …, `n - 1` and follow one another as the game orders them: the next turns the first `i + 1` elements left by one, for the least `i` from 1 whose prefix has not yet been turned `i + 1` times since it last came round. For each permutation, while its first element `k` is not 0, the program reverses its first `k + 1` elements and counts a flip. It prints the checksum, the flips of the even-numbered permutations less those of the odd-numbered ones counting from zero, and then a line `Pfannkuchen(N) = F` with `n` and the most flips of any.

C, C++, Rust, Go, Zig and Goose copy each permutation into one scratch array and flip it in place. Faun's lists never change: a flip builds a new list from the reversed front and the rest, and the next permutation is built the same way.
