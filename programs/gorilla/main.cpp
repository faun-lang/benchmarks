// Gorilla: compress generated time series by delta-of-delta and XOR into bits, decompress it, and check the round trip.
#include <algorithm>
#include <bit>
#include <cstdint>
#include <print>
#include <span>
#include <string>
#include <utility>
#include <vector>

std::uint64_t next_random(std::uint64_t& state) {
    std::uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// The window of meaningful bits the last value wrote, as its leading and trailing zeros.
struct Window {
    int leading, trailing;
};

// Bits written into 64-bit words, most significant first.
struct Bits {
    std::vector<std::uint64_t> words;
    std::size_t length = 0;

    void put(std::uint64_t value, int width) {
        int free = 64 - static_cast<int>(length % 64);
        if (free == 64) words.push_back(0);
        if (width <= free) {
            words.back() |= value << (free - width);
        } else {
            words.back() |= value >> (width - free);
            words.push_back(value << (64 - (width - free)));
        }
        length += width;
    }

    // A delta of delta between -63 and 64 takes 7 bits, up to 256 9 bits, up to 2048 12 bits, and any other 32.
    void put_delta(std::int64_t d) {
        auto field = static_cast<std::uint64_t>(d);
        if (d == 0) {
            put(0, 1);
        } else if (d >= -63 && d <= 64) {
            put(2, 2);
            put(field & 0x7f, 7);
        } else if (d >= -255 && d <= 256) {
            put(6, 3);
            put(field & 0x1ff, 9);
        } else if (d >= -2047 && d <= 2048) {
            put(14, 4);
            put(field & 0xfff, 12);
        } else {
            put(15, 4);
            put(field & 0xffffffff, 32);
        }
    }

    void put_xor(std::uint64_t x, Window& window) {
        if (x == 0) {
            put(0, 1);
            return;
        }
        int leading = std::min(std::countl_zero(x), 31), trailing = std::countr_zero(x);
        if (leading >= window.leading && trailing >= window.trailing) {
            put(2, 2);
        } else {
            put(3, 2);
            put(leading, 5);
            put((64 - leading - trailing) % 64, 6);
            window = {leading, trailing};
        }
        put(x >> window.trailing, 64 - window.leading - window.trailing);
    }
};

struct Reader {
    std::span<const std::uint64_t> words;
    std::size_t position = 0;

    std::uint64_t get(int width) {
        int offset = static_cast<int>(position % 64), free = 64 - offset;
        std::size_t index = position / 64;
        position += width;
        std::uint64_t word = words[index] << offset;
        if (width <= free) return word >> (64 - width);
        int rest = width - free;
        return word >> offset << rest | words[index + 1] >> (64 - rest);
    }

    std::int64_t get_signed(int width) {
        auto field = static_cast<std::int64_t>(get(width));
        return field > std::int64_t{1} << (width - 1) ? field - (std::int64_t{1} << width) : field;
    }

    std::int64_t get_delta() {
        if (!get(1)) return 0;
        if (!get(1)) return get_signed(7);
        if (!get(1)) return get_signed(9);
        if (!get(1)) return get_signed(12);
        return get_signed(32);
    }

    std::uint64_t get_xor(Window& window) {
        if (!get(1)) return 0;
        if (get(1)) {
            int leading = static_cast<int>(get(5)), length = static_cast<int>(get(6));
            if (length == 0) length = 64;
            window = {leading, 64 - leading - length};
        }
        return get(64 - window.leading - window.trailing) << window.trailing;
    }
};

Bits compress(const std::vector<std::int64_t>& times, const std::vector<double>& values) {
    Bits bits;
    bits.put(times[0], 64);
    bits.put(std::bit_cast<std::uint64_t>(values[0]), 64);
    std::int64_t delta = 0;
    Window window{64, 64};
    for (std::size_t i = 1; i < times.size(); i++) {
        std::int64_t next = times[i] - times[i - 1];
        bits.put_delta(next - delta);
        delta = next;
        bits.put_xor(std::bit_cast<std::uint64_t>(values[i]) ^ std::bit_cast<std::uint64_t>(values[i - 1]), window);
    }
    return bits;
}

std::pair<std::vector<std::int64_t>, std::vector<double>> decompress(std::span<const std::uint64_t> words,
                                                                     std::size_t n) {
    Reader reader{words};
    std::vector<std::int64_t> times;
    std::vector<double> values;
    times.reserve(n);
    values.reserve(n);
    times.push_back(reader.get(64));
    std::uint64_t value = reader.get(64);
    values.push_back(std::bit_cast<double>(value));
    std::int64_t delta = 0;
    Window window{0, 0};
    for (std::size_t i = 1; i < n; i++) {
        delta += reader.get_delta();
        times.push_back(times.back() + delta);
        value ^= reader.get_xor(window);
        values.push_back(std::bit_cast<double>(value));
    }
    return {std::move(times), std::move(values)};
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1;
    std::uint64_t state = 0;
    std::int64_t time = 1700000000, eighths = 80000;
    std::vector<std::int64_t> times;
    std::vector<double> values;
    times.reserve(n);
    values.reserve(n);
    for (std::size_t i = 0; i < n; i++) {
        std::uint64_t r = next_random(state);
        if (r % 16 < 12) time += 60;
        else if (r % 16 < 15) time += 40 + static_cast<std::int64_t>(r / 16 % 41);
        else time += 60 + static_cast<std::int64_t>(r / 16 % 4000);
        std::uint64_t s = next_random(state);
        if (s % 4 != 0) eighths += static_cast<std::int64_t>(s / 4 % 33) - 16;
        times.push_back(time);
        values.push_back(static_cast<double>(eighths) / 8.0);
    }

    Bits bits = compress(times, values);
    auto [restored_times, restored_values] = decompress(bits.words, n);
    if (restored_times != times || restored_values != values) {
        std::println(stderr, "the round trip changed the samples");
        return 1;
    }
    std::uint64_t checksum = 0;
    for (std::size_t i = 0; i < n; i++)
        checksum += static_cast<std::uint64_t>(restored_times[i]) ^ std::bit_cast<std::uint64_t>(restored_values[i]);
    std::println("{}\n{}", bits.length, checksum);
}
