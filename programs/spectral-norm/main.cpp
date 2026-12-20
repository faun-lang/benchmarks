// Spectral norm: estimate the largest singular value of an infinite matrix by the power method.
#include <cmath>
#include <cstddef>
#include <print>
#include <string>
#include <vector>

using Vector = std::vector<double>;

double entry(int i, int j) {
    return 1.0 / ((i + j) * (i + j + 1) / 2 + i + 1);
}

void times(const Vector& u, Vector& out) {
    for (int i = 0; i < std::ssize(out); i++) {
        double sum = 0;
        for (int j = 0; j < std::ssize(u); j++) sum += entry(i, j) * u[j];
        out[i] = sum;
    }
}

void times_transposed(const Vector& u, Vector& out) {
    for (int i = 0; i < std::ssize(out); i++) {
        double sum = 0;
        for (int j = 0; j < std::ssize(u); j++) sum += entry(j, i) * u[j];
        out[i] = sum;
    }
}

void times_both(const Vector& u, Vector& out) {
    Vector v(u.size());
    times(u, v);
    times_transposed(v, out);
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 100;
    Vector u(n, 1), v(n);
    for (int i = 0; i < 10; i++) {
        times_both(u, v);
        times_both(v, u);
    }
    double uv = 0, vv = 0;
    for (std::size_t i = 0; i < n; i++) {
        uv += u[i] * v[i];
        vv += v[i] * v[i];
    }
    std::println("{:.9f}", std::sqrt(uv / vv));
}
