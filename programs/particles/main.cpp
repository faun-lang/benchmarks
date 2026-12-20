// Particles: drop particles under gravity, bouncing each off the floor.
#include <cstdint>
#include <print>
#include <string>
#include <vector>

constexpr int steps = 1000;

struct Particle {
    double x, y, z, vx, vy, vz;
};

class SplitMix64 {
    std::uint64_t state;

public:
    explicit SplitMix64(std::uint64_t seed) : state(seed) {}

    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }
};

double speed(std::uint64_t bits) { return (static_cast<double>(bits & 255) - 128) / 16; }

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    SplitMix64 random(42);
    std::vector<Particle> particles;
    particles.reserve(n);
    for (std::size_t i = 0; i < n; i++) {
        std::uint64_t r = random.next();
        particles.push_back({
            static_cast<double>(r & 1023), static_cast<double>(r >> 10 & 1023), static_cast<double>(r >> 20 & 1023),
            speed(r >> 30), speed(r >> 38), speed(r >> 46),
        });
    }

    for (int step = 0; step < steps; step++) {
        for (Particle& p : particles) {
            p.vy -= 0.0625;
            p.x += p.vx;
            p.y += p.vy;
            p.z += p.vz;
            if (p.y < 0) {
                p.y = -p.y;
                p.vy = -p.vy;
            }
        }
    }

    std::int64_t places = 0, speeds = 0;
    for (const Particle& p : particles) {
        auto sixteenths = [](double v) { return static_cast<std::int64_t>(v * 16); };
        places += sixteenths(p.x) + sixteenths(p.y) + sixteenths(p.z);
        speeds += sixteenths(p.vx) + sixteenths(p.vy) + sixteenths(p.vz);
    }
    std::println("{} {}", places, speeds);
}
