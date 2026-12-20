// Respond: build a response to each request, write it out as JSON, and drop both.
#include <cstdint>
#include <format>
#include <iterator>
#include <print>
#include <ranges>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

constexpr std::string_view name_chars = "abcdefghijklmnopqrstuvwxyz\"\\";
constexpr std::string_view sku_chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";

struct Item {
    std::string sku;
    std::uint64_t quantity, price;
};

struct Response {
    std::uint64_t id;
    std::string user;
    std::vector<Item> items;
};

// SplitMix64.
struct Random {
    std::uint64_t state = 0;

    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }

    std::uint64_t below(std::uint64_t n) { return next() % n; }

    std::string text(std::string_view chars, std::uint64_t length) {
        std::string text(length, ' ');
        for (char& c : text) c = chars[below(chars.size())];
        return text;
    }

    Response request() {
        Response response;
        response.id = below(1000000);
        response.user = text(name_chars, 3 + below(8));
        std::uint64_t count = 1 + below(8);
        for (std::uint64_t i = 0; i < count; i++) {
            std::string sku = text(sku_chars, 4 + below(5));
            std::uint64_t quantity = 1 + below(5);
            response.items.push_back({std::move(sku), quantity, 100 + below(99900)});
        }
        return response;
    }
};

void push_quoted(std::string& out, std::string_view text) {
    out += '"';
    for (char c : text) {
        if (c == '"' || c == '\\') out += '\\';
        out += c;
    }
    out += '"';
}

std::string to_json(const Response& response) {
    std::string out;
    std::format_to(std::back_inserter(out), "{{\"id\":{},\"user\":", response.id);
    push_quoted(out, response.user);
    out += ",\"items\":[";
    std::uint64_t total = 0;
    for (const auto& [i, item] : std::views::enumerate(response.items)) {
        if (i > 0) out += ',';
        out += "{\"sku\":";
        push_quoted(out, item.sku);
        std::format_to(std::back_inserter(out), ",\"qty\":{},\"price\":{}}}", item.quantity, item.price);
        total += item.quantity * item.price;
    }
    std::format_to(std::back_inserter(out), "],\"total\":{}}}", total);
    return out;
}

int main(int argc, char** argv) {
    long requests = argc > 1 ? std::stol(argv[1]) : 1000;
    Random random;
    std::uint64_t bytes = 0, hash = 0xcbf29ce484222325;
    for (long i = 0; i < requests; i++) {
        std::string json = to_json(random.request());
        bytes += json.size();
        // FNV-1a.
        for (unsigned char byte : json) hash = (hash ^ byte) * 0x100000001b3;
    }
    std::println("{}\n{}", bytes, hash);
}
