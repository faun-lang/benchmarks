// Suffix array: sort the suffixes of a generated text by prefix doubling, then find their common prefixes by Kasai's algorithm.
#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <numeric>
#include <print>
#include <string>
#include <utility>
#include <vector>

class SplitMix64 {
    std::uint64_t state = 0;

public:
    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }
};

// Now and then a letter, and otherwise a copy of a stretch of the text so far.
std::vector<std::uint8_t> generate(std::size_t length) {
    std::vector<std::uint8_t> text;
    text.reserve(length + 64);
    SplitMix64 random;
    while (text.size() < length) {
        std::uint64_t r = random.next();
        std::size_t at = text.size();
        if (at < 64 || r % 4 == 0) {
            text.push_back('a' + r / 4 % 4);
        } else {
            std::size_t count = 8 + r / 16 % 56, from = (r >> 32) % at;
            for (std::size_t i = 0; i < count; i++) text.push_back(text[from + i]);
        }
    }
    text.resize(length);
    return text;
}

// Sorts `order` stably by rank into `sa`; ranks are below `classes`.
void sort_by_rank(const std::vector<std::uint32_t>& order, const std::vector<std::uint32_t>& rank,
                  std::size_t classes, std::vector<std::uint32_t>& count, std::vector<std::uint32_t>& sa) {
    std::fill_n(count.begin(), classes, 0);
    for (std::uint32_t r : rank) count[r]++;
    std::partial_sum(count.begin(), count.begin() + classes, count.begin());
    for (std::size_t j = order.size(); j-- > 0;) sa[--count[rank[order[j]]]] = order[j];
}

// Ranks count from 1, and a position past the end ranks 0.
std::vector<std::uint32_t> suffix_array(const std::vector<std::uint8_t>& text) {
    std::size_t n = text.size();
    std::vector<std::uint32_t> sa(n), order(n), rank(text.begin(), text.end()), next(n);
    std::vector<std::uint32_t> count(std::max<std::size_t>(n + 1, 256));
    std::iota(order.begin(), order.end(), 0);
    sort_by_rank(order, rank, 256, count, sa);
    for (std::size_t k = 1;; k *= 2) {
        // By the rank k further on: those past the end first, then in the order of sa.
        std::size_t m = 0;
        for (std::size_t i = n > k ? n - k : 0; i < n; i++) order[m++] = i;
        for (std::uint32_t s : sa)
            if (s >= k) order[m++] = s - k;
        sort_by_rank(order, rank, rank[sa[n - 1]] + 1, count, sa);
        next[sa[0]] = 1;
        for (std::size_t j = 1; j < n; j++) {
            std::uint32_t a = sa[j - 1], b = sa[j];
            std::uint32_t a_after = a + k < n ? rank[a + k] : 0, b_after = b + k < n ? rank[b + k] : 0;
            next[b] = next[a] + (rank[a] != rank[b] || a_after != b_after);
        }
        std::swap(rank, next);
        if (rank[sa[n - 1]] == n) break;
    }
    return sa;
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    std::vector<std::uint8_t> text = generate(n);
    std::vector<std::uint32_t> sa = suffix_array(text);

    std::vector<std::uint32_t> rank(n);
    for (std::size_t r = 0; r < n; r++) rank[sa[r]] = r;
    std::uint64_t sum = 0, largest = 0;
    std::size_t h = 0;
    for (std::size_t i = 0; i < n; i++) {
        if (rank[i] == 0) {
            h = 0;
            continue;
        }
        std::size_t j = sa[rank[i] - 1];
        while (i + h < n && j + h < n && text[i + h] == text[j + h]) h++;
        sum += h;
        largest = std::max<std::uint64_t>(largest, h);
        if (h > 0) h--;
    }

    std::uint64_t checksum = 0xcbf29ce484222325;
    for (std::uint32_t s : sa) checksum = (checksum ^ s) * 0x100000001b3;
    std::println("{} {}\n{}", sum, largest, checksum);
}
