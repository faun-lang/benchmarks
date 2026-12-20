// CD: detect aircraft that come within a mile of each other, testing only those that share a voxel.
#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <print>
#include <ranges>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

constexpr int frames = 100;
constexpr double width = 1000.0, height = 10.0;

struct Vector {
    double x, y, z;

    Vector operator-(const Vector& other) const { return {x - other.x, y - other.y, z - other.z}; }
    double dot(const Vector& other) const { return x * other.x + y * other.y + z * other.z; }
};

struct Aircraft {
    Vector position, velocity;
};

// The times from 0 to 1 at which a point moving from `from` by `by` is within
// half a mile of the voxel that starts at `low`, as the first and last.
std::pair<double, double> between(double low, double from, double by) {
    double high = low + 2.5;
    low -= 0.5;
    if (by == 0) {
        bool inside = low <= from && from <= high;
        return inside ? std::pair(0.0, 1.0) : std::pair(1.0, 0.0);
    }
    double a = (low - from) / by, b = (high - from) / by;
    return std::minmax(a, b);
}

struct Motion {
    Vector from, to;

    // Whether the motion passes within half a mile of voxel (x, y), seen from above.
    bool touches(std::int64_t x, std::int64_t y) const {
        auto [first_x, last_x] = between(double(2 * x), from.x, to.x - from.x);
        auto [first_y, last_y] = between(double(2 * y), from.y, to.y - from.y);
        return std::max(0.0, std::max(first_x, first_y)) <= std::min(1.0, std::min(last_x, last_y));
    }

    // Whether the two aircraft come within a mile of each other during their motions.
    bool collides(const Motion& other) const {
        Vector p = other.from - from;
        Vector w = (other.to - other.from) - (to - from);
        double a = w.dot(w);
        double b = 2 * p.dot(w);
        double c = p.dot(p) - 1;
        if (a == 0) return c <= 0;
        double discriminant = b * b - 4 * a * c;
        if (discriminant < 0) return false;
        double root = std::sqrt(discriminant);
        return (-b - root) / (2 * a) <= 1 && (-b + root) / (2 * a) >= 0;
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

    double uniform() { return double(next() >> 11) / 9007199254740992.0; }
};

// Moves along one axis, bouncing off the walls at 0 and `limit`.
void fly(double& position, double& velocity, double limit) {
    position += velocity;
    if (position < 0) {
        position = -position;
        velocity = -velocity;
    } else if (position > limit) {
        position = limit - (position - limit);
        velocity = -velocity;
    }
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    double depth = double(n) / 50;
    SplitMix64 random{42};
    std::vector<Aircraft> aircraft(n);
    for (auto& a : aircraft) {
        a.position.x = random.uniform() * width;
        a.position.y = random.uniform() * depth;
        a.position.z = random.uniform() * height;
        a.velocity.x = random.uniform() * 2 - 1;
        a.velocity.y = random.uniform() * 2 - 1;
        a.velocity.z = random.uniform() * 0.2 - 0.1;
    }

    std::vector<Motion> motions(n);
    std::uint64_t entries = 0, pairs = 0, collisions = 0;
    for (int frame = 0; frame < frames; frame++) {
        for (auto [a, m] : std::views::zip(aircraft, motions)) {
            m.from = a.position;
            fly(a.position.x, a.velocity.x, width);
            fly(a.position.y, a.velocity.y, depth);
            fly(a.position.z, a.velocity.z, height);
            m.to = a.position;
        }

        // Each voxel's motions, by number, keyed by its x in the high half and its y in the low.
        std::unordered_map<std::uint64_t, std::vector<std::size_t>> voxels;
        for (std::size_t i = 0; i < n; i++) {
            const Motion& m = motions[i];
            auto x0 = std::int64_t(std::floor((std::min(m.from.x, m.to.x) - 0.5) / 2));
            auto x1 = std::int64_t(std::floor((std::max(m.from.x, m.to.x) + 0.5) / 2));
            auto y0 = std::int64_t(std::floor((std::min(m.from.y, m.to.y) - 0.5) / 2));
            auto y1 = std::int64_t(std::floor((std::max(m.from.y, m.to.y) + 0.5) / 2));
            for (std::int64_t x = x0; x <= x1; x++)
                for (std::int64_t y = y0; y <= y1; y++)
                    if (m.touches(x, y)) voxels[std::uint64_t(x) << 32 | std::uint32_t(y)].push_back(i);
        }

        for (const auto& group : voxels | std::views::values) {
            entries += group.size();
            for (std::size_t i = 0; i < group.size(); i++) {
                for (std::size_t j = i + 1; j < group.size(); j++) {
                    pairs++;
                    if (motions[group[i]].collides(motions[group[j]])) collisions++;
                }
            }
        }
    }
    std::println("{} {} {}", entries, pairs, collisions);
}
