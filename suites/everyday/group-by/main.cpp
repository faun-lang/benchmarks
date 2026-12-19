// Group by: one function that groups anything, used on purchases twice.
#include <algorithm>
#include <cstdint>
#include <functional>
#include <iostream>
#include <print>
#include <ranges>
#include <string>
#include <type_traits>
#include <unordered_map>
#include <utility>
#include <vector>

template <typename T, typename Key, typename K = std::invoke_result_t<Key, const T&>>
std::unordered_map<K, std::vector<const T*>> group_by(const std::vector<T>& items, Key key) {
    std::unordered_map<K, std::vector<const T*>> groups;
    for (const T& item : items) groups[key(item)].push_back(&item);
    return groups;
}

struct Purchase {
    std::string customer, item;
    std::uint64_t cents;
};

int main() {
    std::ios::sync_with_stdio(false);
    std::vector<Purchase> purchases;
    Purchase purchase;
    while (std::cin >> purchase.customer >> purchase.item >> purchase.cents)
        purchases.push_back(purchase);

    std::vector<std::pair<std::uint64_t, std::string>> spending;
    for (auto& [customer, bought] : group_by(purchases, [](const Purchase& p) { return p.customer; })) {
        std::uint64_t cents = 0;
        for (const Purchase* p : bought) cents += p->cents;
        spending.emplace_back(cents, customer);
    }
    std::ranges::sort(spending, [](const auto& a, const auto& b) {
        return a.first != b.first ? a.first > b.first : a.second < b.second;
    });
    for (const auto& [cents, customer] : spending | std::views::take(3))
        std::println("{} spent {}", customer, cents);

    std::vector<std::pair<std::size_t, std::size_t>> lengths;
    for (auto& [length, bought] : group_by(purchases, [](const Purchase& p) { return p.item.size(); }))
        lengths.emplace_back(length, bought.size());
    std::ranges::sort(lengths);
    for (auto [length, count] : lengths) std::println("{} items of {} letters", count, length);
}
