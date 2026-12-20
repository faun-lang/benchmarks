// Towers: solve the towers of Hanoi again and again, each pile a linked stack of disks.
#include <array>
#include <memory>
#include <print>
#include <stdexcept>
#include <string>
#include <utility>

struct Disk {
    long size;
    std::unique_ptr<Disk> below;
};

class Towers {
    std::array<std::unique_ptr<Disk>, 3> piles;

public:
    long moves = 0;

    void put(int pile, std::unique_ptr<Disk> disk) {
        if (piles[pile] && disk->size > piles[pile]->size) throw std::logic_error("a larger disk on a smaller one");
        disk->below = std::move(piles[pile]);
        piles[pile] = std::move(disk);
    }

    std::unique_ptr<Disk> take(int pile) {
        std::unique_ptr<Disk> disk = std::move(piles[pile]);
        if (disk) piles[pile] = std::move(disk->below);
        return disk;
    }

    void move(int disks, int from, int to) {
        if (disks == 0) return;
        int via = 3 - from - to;
        move(disks - 1, from, via);
        put(to, take(from));
        moves++;
        move(disks - 1, via, to);
    }
};

int main(int argc, char** argv) {
    long runs = argc > 1 ? std::stol(argv[1]) : 1;
    Towers towers;
    long sizes = 0;
    for (long run = 0; run < runs; run++) {
        for (long size = run + 12; size >= run; size--) towers.put(0, std::make_unique<Disk>(size, nullptr));
        towers.move(13, 0, 1);
        while (auto disk = towers.take(1)) sizes += disk->size;
    }
    std::println("{} {}", towers.moves, sizes);
}
