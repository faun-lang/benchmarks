// Records: log events of four kinds, and add the log up ten times.
#include <cstdint>
#include <print>
#include <string>
#include <variant>
#include <vector>

struct Tick {
    std::int64_t weight(std::int64_t) const { return 1; }
};

struct Move {
    std::int32_t id;
    std::int16_t dx, dy;

    std::int64_t weight(std::int64_t pass) const { return id + pass * dx + dy; }
};

struct Say {
    std::int32_t id;
    std::string word;

    std::int64_t weight(std::int64_t pass) const {
        return id + pass * static_cast<std::int64_t>(word.size()) + word[0];
    }
};

struct Quit {
    std::int32_t id;
    std::uint8_t code;

    std::int64_t weight(std::int64_t pass) const { return id + pass * code; }
};

using Event = std::variant<Tick, Move, Say, Quit>;

// SplitMix64.
class Random {
    std::uint64_t state = 0;

public:
    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }

    std::uint64_t below(std::uint64_t n) { return next() % n; }

    Event event() {
        std::uint64_t kind = below(8);
        if (kind < 4) {
            auto id = static_cast<std::int32_t>(below(100000));
            auto dx = static_cast<std::int16_t>(below(201) - 100);
            auto dy = static_cast<std::int16_t>(below(201) - 100);
            return Move{id, dx, dy};
        }
        if (kind < 6) {
            auto id = static_cast<std::int32_t>(below(100000));
            std::string word(4 + below(12), ' ');
            for (char& letter : word) letter = 'a' + below(26);
            return Say{id, std::move(word)};
        }
        if (kind < 7) {
            auto id = static_cast<std::int32_t>(below(100000));
            return Quit{id, static_cast<std::uint8_t>(below(256))};
        }
        return Tick{};
    }
};

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    Random random;
    std::vector<Event> log;
    log.reserve(n);
    for (std::size_t i = 0; i < n; i++) log.push_back(random.event());

    std::int64_t total = 0;
    for (std::int64_t pass = 0; pass < 10; pass++)
        for (const Event& event : log) total += std::visit([&](const auto& e) { return e.weight(pass); }, event);
    std::println("{}", total);
}
