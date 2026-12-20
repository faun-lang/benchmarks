// Save and load: change players at random, save them all as text, and load them back.
#include <array>
#include <charconv>
#include <cstdint>
#include <cstdlib>
#include <format>
#include <iterator>
#include <print>
#include <ranges>
#include <stdexcept>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

constexpr std::array<std::string_view, 16> item_names{
    "sword", "shield", "bow", "arrow", "potion", "scroll", "ring", "amulet",
    "helmet", "boots", "gloves", "cloak", "lantern", "rope", "map", "key",
};

struct Player {
    std::string name;
    std::int64_t level, gold, x, y;
    std::vector<std::string> items;
};

struct Random {
    std::uint64_t state = 0;

    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }

    std::int64_t below(std::uint64_t n) { return next() % n; }
};

void change(std::vector<Player>& players, Random& random) {
    Player& player = players[random.below(players.size())];
    switch (random.below(5)) {
    case 0:
        player.x += random.below(21) - 10;
        player.y += random.below(21) - 10;
        break;
    case 1: player.gold += random.below(1000) - 400; break;
    case 2: player.items.emplace_back(item_names[random.below(16)]); break;
    case 3:
        if (!player.items.empty()) player.items.erase(player.items.begin());
        break;
    case 4: player.level++; break;
    }
}

std::string save(const std::vector<Player>& players) {
    std::string text;
    for (const Player& p : players) {
        std::format_to(std::back_inserter(text), "{} {} {} {} {} ", p.name, p.level, p.gold, p.x, p.y);
        for (const auto& [i, item] : std::views::enumerate(p.items)) {
            if (i) text += ',';
            text += item;
        }
        text += '\n';
    }
    return text;
}

std::int64_t number(std::string_view field) {
    std::int64_t value;
    if (std::from_chars(field.data(), field.data() + field.size(), value).ec != std::errc())
        throw std::invalid_argument("malformed number");
    return value;
}

std::vector<Player> load(std::string_view text) {
    std::vector<Player> players;
    for (auto line : std::views::split(text, '\n')) {
        if (line.empty()) continue;
        std::vector<std::string_view> fields;
        for (auto field : std::views::split(std::string_view(line), ' ')) fields.emplace_back(field);
        if (fields.size() != 6) throw std::invalid_argument("malformed player");
        Player player{std::string(fields[0]), number(fields[1]), number(fields[2]), number(fields[3]),
                      number(fields[4]), {}};
        if (!fields[5].empty())
            for (auto item : std::views::split(fields[5], ',')) player.items.emplace_back(std::string_view(item));
        players.push_back(std::move(player));
    }
    return players;
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::strtoull(argv[1], nullptr, 10) : 1000;
    Random random;
    std::vector<Player> players;
    for (std::size_t i = 0; i < n; i++) {
        std::string name(3 + random.below(8), ' ');
        for (char& letter : name) letter = 'a' + random.below(26);
        players.push_back({std::move(name), 1, 100, 0, 0, {}});
    }

    std::string text = save(players);
    for (int round = 0; round < 20; round++) {
        players = load(text);
        for (std::size_t i = 0; i < n; i++) change(players, random);
        text = save(players);
    }

    std::uint64_t hash = 14695981039346656037u;
    for (unsigned char byte : text) hash = (hash ^ byte) * 1099511628211u;
    std::println("bytes {}\nhash {}", text.size(), hash);
}
