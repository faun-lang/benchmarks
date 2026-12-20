// Access log: find the pages that a web server sent the most for.
#include <algorithm>
#include <charconv>
#include <cstdint>
#include <iostream>
#include <optional>
#include <print>
#include <ranges>
#include <string>
#include <string_view>
#include <unordered_map>
#include <utility>
#include <vector>

struct Request {
    std::string_view path;
    unsigned status;
    std::uint64_t bytes;
};

std::vector<std::string_view> split(std::string_view text, char by) {
    std::vector<std::string_view> parts;
    for (auto part : std::views::split(text, by)) parts.emplace_back(part);
    return parts;
}

template <typename Number> std::optional<Number> number(std::string_view text) {
    Number number;
    auto [end, error] = std::from_chars(text.data(), text.data() + text.size(), number);
    if (error != std::errc() || end != text.data() + text.size()) return {};
    return number;
}

// A line such as `203.0.113.7 - - [06/Dec/2026:10:15:32 +0000] "GET / HTTP/1.1" 200 512`.
std::optional<Request> parse(std::string_view line) {
    auto parts = split(line, '"');
    if (parts.size() != 3) return {};
    auto words = split(parts[1], ' ');
    if (words.size() != 3) return {};
    auto result = parts[2];
    result.remove_prefix(std::min(result.find_first_not_of(' '), result.size()));
    auto space = result.find(' ');
    if (space == result.npos) return {};
    auto status = number<unsigned>(result.substr(0, space));
    auto sent = result.substr(space + 1);
    auto bytes = sent == "-" ? 0 : number<std::uint64_t>(sent);
    if (!status || !bytes) return {};
    return Request{words[1], *status, *bytes};
}

struct Page {
    std::uint64_t requests = 0, bytes = 0;
};

int main() {
    std::ios::sync_with_stdio(false);
    std::unordered_map<std::string, Page> pages;
    std::size_t errors = 0, unreadable = 0;
    std::string line;
    while (std::getline(std::cin, line)) {
        auto request = parse(line);
        if (!request) {
            unreadable++;
            continue;
        }
        if (request->status >= 500) errors++;
        Page& page = pages[std::string(request->path)];
        page.requests++;
        page.bytes += request->bytes;
    }

    std::println("{} pages, {} errors, {} unreadable lines", pages.size(), errors, unreadable);
    std::vector<std::pair<std::string, Page>> busiest(pages.begin(), pages.end());
    std::ranges::sort(busiest, [](const auto& a, const auto& b) {
        if (a.second.bytes != b.second.bytes) return a.second.bytes > b.second.bytes;
        return a.first < b.first;
    });
    for (const auto& [path, page] : busiest | std::views::take(10))
        std::println("{}\t{}\t{}", page.bytes, page.requests, path);
}
