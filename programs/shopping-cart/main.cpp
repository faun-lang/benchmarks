// Shopping cart: change a cart, save it, and go back to what was saved.
#include <algorithm>
#include <cstdint>
#include <iostream>
#include <print>
#include <string>
#include <utility>
#include <vector>

struct Item {
    std::string name;
    std::uint64_t quantity;
};

class Cart {
    std::vector<Item> items;

public:
    void add(const std::string& name, std::uint64_t quantity) {
        auto item = std::ranges::find(items, name, &Item::name);
        if (item != items.end()) item->quantity += quantity;
        else items.push_back({name, quantity});
    }

    void remove(const std::string& name) {
        std::erase_if(items, [&](const Item& item) { return item.name == name; });
    }

    void print(const char* label) const {
        std::print("{}: ", label);
        if (items.empty()) std::print("nothing");
        for (std::size_t i = 0; i < items.size(); i++)
            std::print("{}{} {}", i ? ", " : "", items[i].name, items[i].quantity);
        std::println();
    }
};

int main() {
    std::ios::sync_with_stdio(false);
    Cart cart;
    std::vector<Cart> saved;
    std::string command, name;
    std::uint64_t quantity;
    while (std::cin >> command) {
        if (command == "add" && std::cin >> name >> quantity) {
            cart.add(name, quantity);
        } else if (command == "remove" && std::cin >> name) {
            cart.remove(name);
        } else if (command == "save") {
            saved.push_back(cart);
        } else if (command == "undo" && !saved.empty()) {
            cart = std::move(saved.back());
            saved.pop_back();
        }
    }
    cart.print("in the cart");
    (saved.empty() ? Cart() : saved.back()).print("last saved");
}
