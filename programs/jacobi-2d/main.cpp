// Jacobi-2d: average each point of a grid with its four neighbours, into a second grid and back.
#include <cstddef>
#include <numeric>
#include <print>
#include <string>
#include <vector>

void step(std::size_t n, const std::vector<double>& from, std::vector<double>& to) {
    for (std::size_t i = 1; i < n - 1; i++)
        for (std::size_t j = 1; j < n - 1; j++)
            to[i * n + j] = 0.2 * (from[i * n + j] + from[i * n + j - 1] + from[i * n + j + 1] +
                                   from[(i + 1) * n + j] + from[(i - 1) * n + j]);
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    std::vector<double> a(n * n), b(n * n);
    for (std::size_t i = 0; i < n; i++) {
        for (std::size_t j = 0; j < n; j++) {
            a[i * n + j] = double(i * (j + 2) + 2) / n;
            b[i * n + j] = double(i * (j + 3) + 3) / n;
        }
    }
    for (int t = 0; t < 100; t++) {
        step(n, a, b);
        step(n, b, a);
    }
    double sum = std::accumulate(a.begin(), a.end(), 0.0);
    std::println("{:.6f}", sum / n / n);
}
