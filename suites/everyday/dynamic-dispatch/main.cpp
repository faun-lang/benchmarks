// Dynamic dispatch: send numbers through stages known only at run time.
#include <cstdint>
#include <iostream>
#include <memory>
#include <print>
#include <stdexcept>
#include <string>
#include <vector>

struct Stage {
    virtual ~Stage() = default;
    virtual std::uint64_t apply(std::uint64_t value) const = 0;
};

struct Add : Stage {
    std::uint64_t n;
    explicit Add(std::uint64_t n) : n(n) {}
    std::uint64_t apply(std::uint64_t value) const override { return value + n; }
};

struct Multiply : Stage {
    std::uint64_t n;
    explicit Multiply(std::uint64_t n) : n(n) {}
    std::uint64_t apply(std::uint64_t value) const override { return value * n; }
};

struct Xor : Stage {
    std::uint64_t n;
    explicit Xor(std::uint64_t n) : n(n) {}
    std::uint64_t apply(std::uint64_t value) const override { return value ^ n; }
};

struct Remainder : Stage {
    std::uint64_t n;
    explicit Remainder(std::uint64_t n) : n(n) {}
    std::uint64_t apply(std::uint64_t value) const override { return value % n; }
};

std::unique_ptr<Stage> parse(const std::string& name, std::uint64_t n) {
    if (name == "add") return std::make_unique<Add>(n);
    if (name == "multiply") return std::make_unique<Multiply>(n);
    if (name == "xor") return std::make_unique<Xor>(n);
    if (name == "remainder") return std::make_unique<Remainder>(n);
    throw std::invalid_argument("unknown stage: " + name);
}

int main(int argc, char** argv) {
    std::ios::sync_with_stdio(false);
    if (argc < 2) {
        std::println(stderr, "usage: dynamic-dispatch COUNT < STAGES");
        return 2;
    }
    std::uint64_t count = std::stoull(argv[1]), n;
    std::vector<std::unique_ptr<Stage>> stages;
    for (std::string name; std::cin >> name >> n;) stages.push_back(parse(name, n));

    std::uint64_t sum = 0;
    for (std::uint64_t number = 0; number < count; number++) {
        std::uint64_t value = number;
        for (const auto& stage : stages) value = stage->apply(value);
        sum += value;
    }
    std::println("{}", sum);
}
