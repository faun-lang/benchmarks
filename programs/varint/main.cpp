// Varint: write signed numbers as ZigZag varints and read them back.
#include <cstdint>
#include <print>
#include <string>
#include <vector>

int main(int argc, char** argv) {
    long n = argc > 1 ? std::stol(argv[1]) : 1000;
    std::vector<uint8_t> bytes;
    long state = 1;
    for (long i = 0; i < n; ++i) {
        state = state * 48271 % 2147483647;
        long width = 1L << (1 + state % 31);
        long x = state % width - width / 2;
        long value = x >= 0 ? 2 * x : -2 * x - 1;
        while (value >= 128) {
            bytes.push_back((value & 127) | 128);
            value >>= 7;
        }
        bytes.push_back(value);
    }

    long total = 0, byte_sum = 0, value = 0, shift = 0;
    for (auto byte : bytes) {
        byte_sum += byte;
        value |= static_cast<long>(byte & 127) << shift;
        if (byte < 128) {
            total += (value & 1) ? -(value / 2) - 1 : value / 2;
            shift = value = 0;
        } else {
            shift += 7;
        }
    }
    std::println("{} {} {}", bytes.size(), byte_sum, total);
}
