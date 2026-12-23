# Primes

Finds the prime numbers below a limit with the sieve of Eratosthenes: start with every number, and strike out the multiples of each prime as it is found. What is left is prime. It measures a pass over a large array that writes to every so many places.

The argument is the limit. The numbers from 2 below it start unstruck, and for each n from 2 while n² is below the limit, if n is unstruck, its multiples from n² up are struck out. The program prints how many are left, the primes below the limit, as `168 primes below 1000`.

C strikes numbers out of an array of `bool` from `malloc`, a byte a number. C++ strikes them out of a `std::vector<bool>`, which keeps a bit a number, and counts them with `std::ranges::count`. Rust strikes them out of a `Vec<bool>`, a byte a number, stepping through the multiples with `step_by`. Go strikes them out of a slice of `bool`, a byte a number. Zig strikes them out of a slice of `bool`, a byte a number, and counts them with `std.mem.countScalar`. Goose strikes them out of a growable array of `bool`, a byte a number, and counts them with `count`. Faun strikes them out of a list of `Bool` with `set`, in functions that call themselves; its lists never change, but one that nothing else holds is changed where it lies. Blood stores the flags in a `Vec<bool>` and counts them with a loop.
