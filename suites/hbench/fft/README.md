# FFT

Fills 262,144 complex numbers from the pass's number and transforms them in place by a radix-2 Cooley-Tukey FFT, n times, and prints the sum of every seventeenth result, in hundredths. It measures floating-point butterflies over arrays larger than the first caches, and a bit-reversal permutation.

The size is the number of passes; hbench's is 12. C, Rust, Go and Zig keep the real and imaginary parts in two arrays and refill them each pass. Faun keeps them as two lists, builds each pass's anew with `map`, and transforms them in place with `swap` and `set`, the bit reversal and the butterflies as recursion. Its own `sin` and `cos` give the same bits as glibc's for every angle the transform takes.
