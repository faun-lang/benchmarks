// Fibonacci: find a Fibonacci number by the recursive definition.
#include <print>
#include <string>

long fibonacci(long n) {
    if (n < 2) return n;
    return fibonacci(n - 1) + fibonacci(n - 2);
}

int main(int argc, char** argv) {
    long n = argc > 1 ? std::stol(argv[1]) : 20;
    std::println("{}", fibonacci(n));
}
