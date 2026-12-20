// Support tickets: follow tickets, and turn down what should not happen to one.
#include <cstddef>
#include <expected>
#include <iostream>
#include <print>
#include <string>
#include <unordered_map>
#include <variant>

struct Open {};
struct Assigned {
    std::string who;
};
struct Closed {};
using Ticket = std::variant<Open, Assigned, Closed>;

enum class Refusal { already_closed, not_assigned, already_assigned };

std::expected<Ticket, Refusal> assign(const Ticket& ticket, const std::string& who) {
    if (std::holds_alternative<Closed>(ticket)) return std::unexpected(Refusal::already_closed);
    if (auto assigned = std::get_if<Assigned>(&ticket); assigned && assigned->who == who)
        return std::unexpected(Refusal::already_assigned);
    return Assigned{who};
}

std::expected<Ticket, Refusal> close(const Ticket& ticket) {
    if (std::holds_alternative<Open>(ticket)) return std::unexpected(Refusal::not_assigned);
    if (std::holds_alternative<Closed>(ticket)) return std::unexpected(Refusal::already_closed);
    return Closed{};
}

int main() {
    std::ios::sync_with_stdio(false);
    std::unordered_map<std::string, Ticket> tickets;
    std::size_t refusals[3] = {};
    for (std::string action, id, who; std::cin >> action >> id;) {
        // A ticket is open until something happens to it.
        Ticket& ticket = tickets[id];
        std::expected<Ticket, Refusal> next;
        if (action == "assign" && std::cin >> who) next = assign(ticket, who);
        else if (action == "close") next = close(ticket);
        else continue;
        if (next) ticket = std::move(*next);
        else refusals[static_cast<int>(next.error())]++;
    }
    std::size_t assigned = 0, closed = 0;
    for (const auto& [id, ticket] : tickets) {
        assigned += std::holds_alternative<Assigned>(ticket);
        closed += std::holds_alternative<Closed>(ticket);
    }
    std::println("{} assigned, {} closed", assigned, closed);
    std::println("turned down: {} already closed, {} not assigned, {} already assigned", refusals[0], refusals[1],
                 refusals[2]);
}
