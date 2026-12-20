// Matmul: multiply two n-by-n matrices of doubles by the plain triple loop.
#include <print>
#include <string>
#include <vector>

std::vector<double> generate(int n) {
    std::vector<double> a(n * n);
    double scale = 1.0 / n / n;
    for (int i = 0; i < n; i++)
        for (int j = 0; j < n; j++) a[i * n + j] = scale * (i - j) * (i + j);
    return a;
}

std::vector<double> multiply(int n, const std::vector<double>& a, const std::vector<double>& b) {
    std::vector<double> c(n * n);
    for (int i = 0; i < n; i++)
        for (int k = 0; k < n; k++)
            for (int j = 0; j < n; j++) c[i * n + j] += a[i * n + k] * b[k * n + j];
    return c;
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::stoi(argv[1]) : 1000;
    std::vector<double> a = generate(n), b = generate(n);
    std::vector<double> c = multiply(n, a, b);
    std::println("{:.6f}", c[n / 2 * n + n / 2]);
}
