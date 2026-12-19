// Support tickets: follow tickets, and turn down what shouldn't happen to one.
#include <cstddef>
#include <expected>
#include <iostream>
#include <print>
#include <string>
#include <unordered_map>
#include <utility>
#include <variant>

struct Open {};
struct Assigned {
    std::string who;
};
struct Closed {
    std::string by;
};
using Ticket = std::variant<Open, Assigned, Closed>;

enum class Refusal { already_closed, not_assigned };

std::expected<Ticket, Refusal> assign(const Ticket& ticket, std::string who) {
    if (std::holds_alternative<Closed>(ticket)) return std::unexpected(Refusal::already_closed);
    return Assigned{std::move(who)};
}

std::expected<Ticket, Refusal> close(Ticket& ticket) {
    if (auto* assigned = std::get_if<Assigned>(&ticket)) return Closed{std::move(assigned->who)};
    if (std::holds_alternative<Open>(ticket)) return std::unexpected(Refusal::not_assigned);
    return std::unexpected(Refusal::already_closed);
}

int main() {
    std::ios::sync_with_stdio(false);
    std::unordered_map<std::string, Ticket> tickets;
    std::size_t already_closed = 0, not_assigned = 0;
    for (std::string action, id, who; std::cin >> action >> id;) {
        // A ticket is open until something happens to it.
        Ticket& ticket = tickets[id];
        std::expected<Ticket, Refusal> moved;
        if (action == "assign" && std::cin >> who) moved = assign(ticket, std::move(who));
        else if (action == "close") moved = close(ticket);
        else continue;
        if (moved) ticket = std::move(*moved);
        else if (moved.error() == Refusal::already_closed) already_closed++;
        else not_assigned++;
    }
    std::size_t assigned = 0, closed = 0;
    for (const auto& [id, ticket] : tickets) {
        assigned += std::holds_alternative<Assigned>(ticket);
        closed += std::holds_alternative<Closed>(ticket);
    }
    std::println("{} assigned, {} closed", assigned, closed);
    std::println("turned down: {} already closed, {} not assigned", already_closed, not_assigned);
}
