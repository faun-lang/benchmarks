// Dead links: follow every address of a site through its redirects, to a page or to nothing.
#include <algorithm>
#include <cstddef>
#include <iostream>
#include <print>
#include <string>
#include <unordered_map>

int main() {
    std::ios::sync_with_stdio(false);
    std::unordered_map<std::string, std::string> site;
    std::string line;
    while (std::getline(std::cin, line)) {
        auto space = line.find(' ');
        if (space == line.npos) continue;
        site[line.substr(0, space)] = line.substr(space + 1);
    }

    std::size_t pages = 0, dead = 0, redirects = 0, longest = 0;
    for (auto link = site.cbegin(); link != site.cend(); ++link) {
        std::size_t followed = 0;
        auto at = link;
        while (at != site.cend() && at->second != "-") {
            followed++;
            at = site.find(at->second);
        }
        if (at == site.cend()) {
            dead++;
        } else {
            pages++;
        }
        redirects += followed;
        longest = std::max(longest, followed);
    }
    std::println("addresses {}\npages reached {}\ndead {}", site.size(), pages, dead);
    std::println("redirects followed {}\nlongest {}", redirects, longest);
}
