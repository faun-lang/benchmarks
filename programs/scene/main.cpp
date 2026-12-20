// Scene: move nodes of a tree that turn and shift what is under them, placing every node anew each frame.
#include <cmath>
#include <cstdint>
#include <memory>
#include <print>
#include <string>
#include <vector>

constexpr int frames = 100;
constexpr int moves = 100;

// A turn by the angle whose cosine and sine are c and s, then a shift by x and y.
struct Transform {
    double c = 1, s = 0, x = 0, y = 0;

    static Transform from(std::uint64_t r) {
        double a = double(r % 64) - 31.5;
        double b = double((r >> 8) % 64) - 31.5;
        double length = std::sqrt(a * a + b * b);
        return {a / length, b / length, double((r >> 16) % 64) - 32.0, double((r >> 24) % 64) - 32.0};
    }

    // `local` carried out, and then this.
    Transform then(const Transform& local) const {
        return {
            c * local.c - s * local.s,
            s * local.c + c * local.s,
            c * local.x - s * local.y + x,
            s * local.x + c * local.y + y,
        };
    }
};

struct SplitMix64 {
    std::uint64_t state = 0;

    std::uint64_t next() {
        state += 0x9e3779b97f4a7c15;
        std::uint64_t z = state;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }
};

struct Node {
    Transform local, world;
    std::vector<std::unique_ptr<Node>> children;

    static std::unique_ptr<Node> build(SplitMix64& random, std::uint64_t depth, std::uint64_t& nodes) {
        std::uint64_t r = random.next();
        auto node = std::make_unique<Node>(Transform::from(r));
        std::uint64_t count = depth > 0 ? 1 + (r >> 32) % 4 : 0;
        nodes++;
        node->children.reserve(count);
        for (std::uint64_t i = 0; i < count; i++) node->children.push_back(build(random, depth - 1, nodes));
        return node;
    }

    // Places the node and those under it, returning the sum of the whole parts of each one's x + y.
    std::int64_t place(const Transform& parent) {
        world = parent.then(local);
        auto sum = std::int64_t(world.x + world.y);
        for (auto& child : children) sum += child->place(world);
        return sum;
    }
};

int main(int argc, char** argv) {
    std::uint64_t depth = argc > 1 ? std::stoull(argv[1]) : 1;
    SplitMix64 random{42};
    std::uint64_t nodes = 0;
    auto root = Node::build(random, depth, nodes);
    std::int64_t total = 0;
    for (int frame = 0; frame < frames; frame++) {
        for (int move = 0; move < moves; move++) {
            Node* node = root.get();
            for (std::uint64_t steps = random.next() % (depth + 1); steps > 0 && !node->children.empty(); steps--)
                node = node->children[random.next() % node->children.size()].get();
            node->local = Transform::from(random.next());
        }
        total += root->place(Transform{});
    }
    std::println("{} {}", nodes, total);
}
