// Fannkuch-redux: count the flips of every permutation's front until 0 comes first.
#include <algorithm>
#include <cstdint>
#include <numeric>
#include <print>
#include <string>
#include <vector>

int flips(std::vector<int>& perm, const std::vector<int>& order) {
    std::ranges::copy(order, perm.begin());
    int flips = 0;
    for (; perm[0] != 0; flips++) std::reverse(perm.begin(), perm.begin() + perm[0] + 1);
    return flips;
}

// Turn the first i + 1 elements left by one, for the shortest prefix that
// has not yet been turned i + 1 times. Returns false after the last permutation.
bool next_permutation(std::vector<int>& order, std::vector<int>& turns) {
    for (int i = 1; i < int(order.size()); i++) {
        std::rotate(order.begin(), order.begin() + 1, order.begin() + i + 1);
        if (++turns[i] <= i) return true;
        turns[i] = 0;
    }
    return false;
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::stoi(argv[1]) : 7;
    std::vector<int> order(n), turns(n), perm(n);
    std::iota(order.begin(), order.end(), 0);
    int checksum = 0, max_flips = 0;
    for (std::int64_t index = 0;; index++) {
        int count = flips(perm, order);
        checksum += index % 2 == 0 ? count : -count;
        max_flips = std::max(max_flips, count);
        if (!next_permutation(order, turns)) break;
    }
    std::println("{}\nPfannkuchen({}) = {}", checksum, n, max_flips);
}
