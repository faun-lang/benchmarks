# Sieve

Counts the primes up to a limit and xors them together, by a sieve of Eratosthenes over the odd numbers, a bit for each. It measures shifts and masks over an array of bytes that outgrows the caches.

The size is the limit; hbench's is 100,000,000. C, Rust, Go and Zig keep the bits in one array of bytes, Zig's from `std.heap.smp_allocator`. Faun keeps them in a list of `U8` that it strikes in place with `update`, and walks it by recursion and a `fold`.
