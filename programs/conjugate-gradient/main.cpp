// Conjugate gradient: solve a sparse symmetric system stored in compressed rows.
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <numeric>
#include <print>
#include <string>
#include <vector>

constexpr int rounds = 20;

class SplitMix64 {
    std::uint64_t state = 0;

public:
    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }

    double fraction() { return (next() >> 11) * 0x1p-53; }
};

struct Edge {
    std::size_t from, to;
    double weight;
};

// Row i's entries are columns[starts[i]] to columns[starts[i + 1]], its diagonal first.
struct Matrix {
    std::vector<std::size_t> starts, columns;
    std::vector<double> values;

    Matrix(std::size_t n, SplitMix64& random) : starts(n + 1, 1) {
        std::vector<Edge> edges;
        for (std::size_t k = 0; k < 4 * n; k++) {
            std::size_t i = random.next() % n, j = random.next() % n;
            double w = random.fraction();
            if (i != j) edges.push_back({i, j, w});
        }

        starts[0] = 0;
        for (auto [i, j, w] : edges) {
            starts[i + 1]++;
            starts[j + 1]++;
        }
        std::partial_sum(starts.begin(), starts.end(), starts.begin());
        columns.resize(starts[n]);
        values.resize(starts[n]);
        std::vector<std::size_t> filled(starts.begin(), starts.end() - 1);
        for (auto& f : filled) f++;
        for (auto [i, j, w] : edges) {
            columns[filled[i]] = j;
            values[filled[i]++] = -w;
            columns[filled[j]] = i;
            values[filled[j]++] = -w;
        }
        for (std::size_t i = 0; i < n; i++) {
            double sum = 0;
            for (std::size_t k = starts[i] + 1; k < starts[i + 1]; k++) sum -= values[k];
            columns[starts[i]] = i;
            values[starts[i]] = 1 + sum;
        }
    }

    void multiply(const std::vector<double>& p, std::vector<double>& q) const {
        for (std::size_t i = 0; i < q.size(); i++) {
            double sum = 0;
            for (std::size_t k = starts[i]; k < starts[i + 1]; k++) sum += values[k] * p[columns[k]];
            q[i] = sum;
        }
    }
};

double dot(const std::vector<double>& u, const std::vector<double>& v) {
    return std::inner_product(u.begin(), u.end(), v.begin(), 0.0);
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    SplitMix64 random;
    Matrix a(n, random);
    std::vector<double> x(n), r(n), q(n);
    for (auto& value : r) value = random.fraction();
    std::vector<double> p = r;

    double rr = dot(r, r);
    for (int round = 0; round < rounds; round++) {
        a.multiply(p, q);
        double alpha = rr / dot(p, q);
        for (std::size_t i = 0; i < n; i++) {
            x[i] += alpha * p[i];
            r[i] -= alpha * q[i];
        }
        double next = dot(r, r), beta = next / rr;
        for (std::size_t i = 0; i < n; i++) p[i] = r[i] + beta * p[i];
        rr = next;
    }

    std::println("residual {:.9f}", std::sqrt(rr));
    std::println("sum {:.9f}", std::accumulate(x.begin(), x.end(), 0.0));
}
