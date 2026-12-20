// Fasta: write a repeated DNA sequence and two random ones, sixty bases to a line.
#include <array>
#include <iostream>
#include <span>
#include <string>
#include <string_view>

struct Base {
    char code;
    double probability;
};

constexpr std::string_view alu =
    "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGGGAGGCCGAGGCGGGCGGATCACCTGAGG"
    "TCAGGAGTTCGAGACCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAATACAAAAATTAGCCG"
    "GGCGTGGTGGCGCGCGCCTGTAATCCCAGCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG"
    "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCCAGCCTGGGCGACAGAGCGAGACTCCGTC"
    "TCAAAAA";

constexpr std::array<Base, 15> iub{{
    {'a', 0.27}, {'c', 0.12}, {'g', 0.12}, {'t', 0.27}, {'B', 0.02},
    {'D', 0.02}, {'H', 0.02}, {'K', 0.02}, {'M', 0.02}, {'N', 0.02},
    {'R', 0.02}, {'S', 0.02}, {'V', 0.02}, {'W', 0.02}, {'Y', 0.02},
}};

constexpr std::array<Base, 4> homo_sapiens{{
    {'a', 0.3029549426680},
    {'c', 0.1979883004921},
    {'g', 0.1975473066391},
    {'t', 0.3015094502008},
}};

struct Random {
    unsigned seed = 42;

    double fraction() {
        seed = (seed * 3877 + 29573) % 139968;
        return seed / 139968.0;
    }
};

char pick(std::span<const Base> table, double fraction) {
    for (const Base& base : table) {
        fraction -= base.probability;
        if (fraction < 0) return base.code;
    }
    return table.back().code;
}

void repeat(std::string_view sequence, int n) {
    for (int i = 0; i < n; i++) {
        std::cout.put(sequence[i % sequence.size()]);
        if (i % 60 == 59) std::cout.put('\n');
    }
    if (n % 60 != 0) std::cout.put('\n');
}

void random_bases(std::span<const Base> table, int n, Random& random) {
    for (int i = 0; i < n; i++) {
        std::cout.put(pick(table, random.fraction()));
        if (i % 60 == 59) std::cout.put('\n');
    }
    if (n % 60 != 0) std::cout.put('\n');
}

int main(int argc, char** argv) {
    std::ios::sync_with_stdio(false);
    int n = argc > 1 ? std::stoi(argv[1]) : 1000;
    Random random;
    std::cout << ">ONE Homo sapiens alu\n";
    repeat(alu, 2 * n);
    std::cout << ">TWO IUB ambiguity codes\n";
    random_bases(iub, 3 * n, random);
    std::cout << ">THREE Homo sapiens frequency\n";
    random_bases(homo_sapiens, 5 * n, random);
}
