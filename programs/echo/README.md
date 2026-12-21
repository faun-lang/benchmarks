# Echo

Mix a byte signal with a copy delayed by 4096 samples, 64 times. Print the sum of the final samples.

The argument is the number of samples. Starting at 12345, advance a 64-bit xorshift generator once per sample, XORing the state in turn with itself shifted left 13, right 7 and left 17 bits. Take the low byte of each new state. Each pass copies the first 4096 samples unchanged and replaces each later sample with the average of that sample and the one 4096 places earlier in the previous pass, rounding down. Alternate between two buffers.

C allocates two arrays and adds samples as integers. C++ passes spans of two vectors and sums with `accumulate`. Faun maps over the output positions and looks up samples in the input list. Go widens each byte to an integer before adding. Goose builds its buffers by appending samples and passes slices to the mixer. Rust sums two samples in a 16-bit integer and totals the signal with an iterator. Zig allocates slices and widens the first operand of each sum.
