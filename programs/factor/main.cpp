// Factor: factor random numbers into primes by Pollard's rho and Miller–Rabin.
#include <algorithm>
#include <bit>
#include <cstdint>
#include <print>
#include <string>
#include <utility>
#include <vector>

struct SplitMix64 {
    std::uint64_t state = 0;

    std::uint64_t next() {
        state += 0x9e3779b97f4a7c15;
        std::uint64_t z = state;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }
};

std::uint64_t power(std::uint64_t base, std::uint64_t exponent, std::uint64_t m) {
    std::uint64_t result = 1;
    base %= m;
    for (; exponent; exponent >>= 1) {
        if (exponent & 1) result = result * base % m;
        base = base * base % m;
    }
    return result;
}

std::uint64_t gcd(std::uint64_t a, std::uint64_t b) {
    while (b) a = std::exchange(b, a % b);
    return a;
}

// Miller–Rabin with the bases 2, 7 and 61, exact below 2^32.
bool is_prime(std::uint64_t m) {
    int s = std::countr_zero(m - 1);
    std::uint64_t d = (m - 1) >> s;
    for (std::uint64_t a : {2, 7, 61}) {
        if (a >= m) continue;
        std::uint64_t x = power(a, d, m);
        if (x == 1 || x == m - 1) continue;
        bool composite = true;
        for (int r = 1; r < s && composite; r++) {
            x = x * x % m;
            composite = x != m - 1;
        }
        if (composite) return false;
    }
    return true;
}

// A divisor of the composite m other than 1 and m, by Pollard's rho with Floyd's cycle-finding.
std::uint64_t rho(std::uint64_t m) {
    for (std::uint64_t c = 1;; c++) {
        auto f = [&](std::uint64_t v) { return (v * v + c) % m; };
        std::uint64_t x = 2, y = 2, d = 1;
        while (d == 1) {
            x = f(x);
            y = f(f(y));
            d = gcd(x > y ? x - y : y - x, m);
        }
        if (d != m) return d;
    }
}

void factor(std::uint64_t m, std::vector<std::uint64_t>& primes) {
    if (m == 1) return;
    if (is_prime(m)) {
        primes.push_back(m);
        return;
    }
    std::uint64_t d = rho(m);
    factor(d, primes);
    factor(m / d, primes);
}

int main(int argc, char** argv) {
    std::uint64_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    SplitMix64 random;
    std::uint64_t count = 0, largest = 0, smallest = 0;
    std::vector<std::uint64_t> primes;
    for (std::uint64_t i = 0; i < n; i++) {
        std::uint64_t m = random.next() >> 32 | 1;
        primes.clear();
        // Rho does poorly on the smallest primes, so they are divided out first.
        for (std::uint64_t p : {3, 5, 7})
            for (; m % p == 0; m /= p) primes.push_back(p);
        factor(m, primes);
        count += primes.size();
        if (!primes.empty()) {
            auto [low, high] = std::ranges::minmax(primes);
            largest += high;
            smallest += low;
        }
    }
    std::println("factors {}\nlargest {}\nsmallest {}", count, largest, smallest);
}
