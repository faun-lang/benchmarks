// Primes: count the primes below a limit with the sieve of Eratosthenes.
#include <algorithm>
#include <cstddef>
#include <print>
#include <string>
#include <vector>

std::vector<bool> sieve(std::size_t limit) {
    std::vector<bool> prime(limit, true);
    for (std::size_t n = 0; n < std::min<std::size_t>(limit, 2); n++) prime[n] = false;
    for (std::size_t n = 2; n * n < limit; n++)
        if (prime[n])
            for (std::size_t multiple = n * n; multiple < limit; multiple += n) prime[multiple] = false;
    return prime;
}

int main(int argc, char** argv) {
    if (argc < 2) {
        std::println(stderr, "usage: primes LIMIT");
        return 2;
    }
    std::size_t limit = std::stoull(argv[1]);
    auto prime = sieve(limit);
    std::println("{} primes below {}", std::ranges::count(prime, true), limit);
}
