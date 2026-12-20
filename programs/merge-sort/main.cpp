// Merge sort: sort a linked list of random numbers by merging sorted halves.
#include <cstddef>
#include <cstdint>
#include <memory>
#include <print>
#include <string>
#include <utility>

struct Node;
using List = std::unique_ptr<Node>;

struct Node {
    std::uint32_t value;
    List next;
};

List merge(List left, List right) {
    List head;
    List* tail = &head;
    while (left && right) {
        List& smaller = left->value <= right->value ? left : right;
        *tail = std::move(smaller);
        smaller = std::move((*tail)->next);
        tail = &(*tail)->next;
    }
    *tail = left ? std::move(left) : std::move(right);
    return head;
}

List sort(List list, std::size_t length) {
    if (length < 2) return list;
    Node* last = list.get();
    for (std::size_t i = 1; i < length / 2; i++) last = last->next.get();
    List right = std::move(last->next);
    return merge(sort(std::move(list), length / 2), sort(std::move(right), length - length / 2));
}

int main(int argc, char** argv) {
    std::size_t length = argc > 1 ? std::stoull(argv[1]) : 1000;
    List list;
    std::uint32_t random = 1;
    for (std::size_t i = 0; i < length; i++) {
        random = random * 22695477 + 1;
        list = std::make_unique<Node>(random, std::move(list));
    }
    list = sort(std::move(list), length);
    std::uint32_t smallest = list->value, middle = 0, largest = 0;
    // Taking the list apart a node at a time, since destroying it whole would recurse once per node.
    for (std::size_t i = 0; list; i++) {
        if (i == length / 2) middle = list->value;
        largest = list->value;
        list = std::move(list->next);
    }
    std::println("{} {} {}", smallest, middle, largest);
}
