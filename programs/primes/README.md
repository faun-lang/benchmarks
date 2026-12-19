# Primes

Finds the prime numbers below a limit with the sieve of Eratosthenes: start with every number, and strike out the multiples of each prime as it is found. What is left is prime. It measures a pass over a large array that writes to every so many places.

The argument is the limit. The program prints how many primes are below it, as `168 primes below 1000`.

C, Rust, Go, Zig and Goose strike numbers out of an array of a byte per number, and C++ out of a `std::vector<bool>`, which keeps a bit per number, so its sieve takes an eighth of the memory and stays more in the processor's caches. Faun's lists never change, but one that nothing else holds is changed where it lies.
