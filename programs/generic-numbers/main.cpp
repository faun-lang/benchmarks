// Generic numbers: one polynomial evaluator used with integers, doubles and integers modulo a prime.
#include <concepts>
#include <cstdint>
#include <print>
#include <ranges>
#include <span>
#include <string>
#include <vector>

template <typename T>
concept Number = std::default_initializable<T> && requires(T a) {
    { a + a } -> std::same_as<T>;
    { a * a } -> std::same_as<T>;
};

template <Number T>
T horner(std::span<const T> coefficients, T x) {
    T p{};
    for (const T& c : coefficients | std::views::reverse) p = p * x + c;
    return p;
}

template <Number T>
T sum_at(std::span<const T> coefficients, std::span<const T> points) {
    T sum{};
    for (const T& x : points) sum = sum + horner(coefficients, x);
    return sum;
}

struct Modular {
    static constexpr std::uint64_t prime = 1000000007;
    std::uint64_t value = 0;

    Modular operator+(Modular other) const { return {(value + other.value) % prime}; }
    Modular operator*(Modular other) const { return {value * other.value % prime}; }
};

struct Random {
    std::uint64_t state = 0;

    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }
};

// The sum at `count` points of the polynomial of degree 63, its
// coefficients and then the points drawn from a fresh generator.
template <Number T>
T evaluate(std::size_t count, auto convert) {
    Random random;
    std::vector<T> coefficients(64), points(count);
    for (T& c : coefficients) c = convert(random.next());
    for (T& x : points) x = convert(random.next());
    return sum_at<T>(coefficients, points);
}

int main(int argc, char** argv) {
    std::size_t count = argc > 1 ? std::stoull(argv[1]) : 1000;
    std::println("integers {}", evaluate<std::uint64_t>(count, [](std::uint64_t draw) { return draw; }));
    std::println("doubles {:.9f}", evaluate<double>(count, [](std::uint64_t draw) {
        return (draw >> 11) * 0x1p-53 * 2 - 1;
    }));
    std::println("modular {}", evaluate<Modular>(count, [](std::uint64_t draw) {
        return Modular{draw % Modular::prime};
    }).value);
}
