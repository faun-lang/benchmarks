// FFT: transform 262,144 complex numbers by a radix-2 fast Fourier transform, again and again.
#include <cmath>
#include <complex>
#include <cstddef>
#include <numbers>
#include <print>
#include <string>
#include <utility>
#include <vector>

constexpr std::size_t size = 262144;

using Complex = std::complex<double>;

void fft(std::vector<Complex>& x) {
    std::size_t n = x.size();
    for (std::size_t i = 1, j = 0; i < n; i++) {
        std::size_t bit = n >> 1;
        for (; j & bit; bit >>= 1) j ^= bit;
        j ^= bit;
        if (i < j) std::swap(x[i], x[j]);
    }
    for (std::size_t len = 2; len <= n; len <<= 1) {
        double angle = -2 * std::numbers::pi / len;
        Complex turn(std::cos(angle), std::sin(angle));
        for (std::size_t start = 0; start < n; start += len) {
            Complex w = 1;
            for (std::size_t k = start; k < start + len / 2; k++) {
                Complex u = x[k], v = x[k + len / 2] * w;
                x[k] = u + v;
                x[k + len / 2] = u - v;
                w *= turn;
            }
        }
    }
}

int main(int argc, char** argv) {
    int passes = argc > 1 ? std::stoi(argv[1]) : 12;
    std::vector<Complex> x(size);
    Complex sum = 0;
    for (int pass = 0; pass < passes; pass++) {
        for (int i = 0; i < int(size); i++) {
            x[i] = {(((i * 73 + pass * 31 + 19) & 1023) - 512) / 512.0,
                    (((i * 19 + pass * 97 + 7) & 1023) - 512) / 1024.0};
        }
        fft(x);
        for (std::size_t i = 0; i < size; i += 17) sum += x[i];
    }
    std::println("{:.6f} {:.6f}", sum.real(), sum.imag());
}
