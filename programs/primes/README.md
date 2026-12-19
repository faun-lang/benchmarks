# Primes

Finds the prime numbers below a limit with the sieve of Eratosthenes: start with every number, and strike out the multiples of each prime as it is found. What is left is prime.

The size is the limit. C, Rust, Go, Zig and Goose strike numbers out of an array of a byte per number, and C++ out of a `std::vector<bool>`, which keeps a bit per number, so its sieve takes an eighth of the memory and stays more in the processor's caches. Faun's lists never change, but one that nothing else holds is changed where it lies.
