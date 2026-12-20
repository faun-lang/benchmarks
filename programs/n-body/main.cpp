// N-body: simulate the Sun and the four largest planets, a hundredth of a year at a time.
#include <array>
#include <cmath>
#include <numbers>
#include <print>
#include <string>

constexpr double solar_mass = 4 * std::numbers::pi * std::numbers::pi;
constexpr double days_per_year = 365.24;

struct Body {
    double x, y, z, vx, vy, vz, mass;
};

using System = std::array<Body, 5>;

void advance(System& bodies, double dt) {
    for (auto a = bodies.begin(); a != bodies.end(); ++a) {
        for (auto b = a + 1; b != bodies.end(); ++b) {
            double dx = a->x - b->x, dy = a->y - b->y, dz = a->z - b->z;
            double distance = std::sqrt(dx * dx + dy * dy + dz * dz);
            double magnitude = dt / (distance * distance * distance);
            a->vx -= dx * b->mass * magnitude;
            a->vy -= dy * b->mass * magnitude;
            a->vz -= dz * b->mass * magnitude;
            b->vx += dx * a->mass * magnitude;
            b->vy += dy * a->mass * magnitude;
            b->vz += dz * a->mass * magnitude;
        }
    }
    for (auto& a : bodies) {
        a.x += dt * a.vx;
        a.y += dt * a.vy;
        a.z += dt * a.vz;
    }
}

double energy(const System& bodies) {
    double e = 0;
    for (auto a = bodies.begin(); a != bodies.end(); ++a) {
        e += 0.5 * a->mass * (a->vx * a->vx + a->vy * a->vy + a->vz * a->vz);
        for (auto b = a + 1; b != bodies.end(); ++b) {
            double dx = a->x - b->x, dy = a->y - b->y, dz = a->z - b->z;
            e -= a->mass * b->mass / std::sqrt(dx * dx + dy * dy + dz * dz);
        }
    }
    return e;
}

int main(int argc, char** argv) {
    int steps = argc > 1 ? std::stoi(argv[1]) : 1000;

    // Velocities in distance per day and masses in solar masses, until the loop below scales them.
    System bodies{{
        {0, 0, 0, 0, 0, 0, 1}, // Sun
        {4.84143144246472090e+00, -1.16032004402742839e+00, -1.03622044471123109e-01,
         1.66007664274403694e-03, 7.69901118419740425e-03, -6.90460016972063023e-05,
         9.54791938424326609e-04}, // Jupiter
        {8.34336671824457987e+00, 4.12479856412430479e+00, -4.03523417114321381e-01,
         -2.76742510726862411e-03, 4.99852801234917238e-03, 2.30417297573763929e-05,
         2.85885980666130812e-04}, // Saturn
        {1.28943695621391310e+01, -1.51111514016986312e+01, -2.23307578892655734e-01,
         2.96460137564761618e-03, 2.37847173959480950e-03, -2.96589568540237556e-05,
         4.36624404335156298e-05}, // Uranus
        {1.53796971148509165e+01, -2.59193146099879641e+01, 1.79258772950371181e-01,
         2.68067772490389322e-03, 1.62824170038242295e-03, -9.51592254519715870e-05,
         5.15138902046611451e-05}, // Neptune
    }};
    double px = 0, py = 0, pz = 0;
    for (auto& a : bodies) {
        a.vx *= days_per_year;
        a.vy *= days_per_year;
        a.vz *= days_per_year;
        a.mass *= solar_mass;
        px += a.vx * a.mass;
        py += a.vy * a.mass;
        pz += a.vz * a.mass;
    }
    // The Sun moves so that the system's momentum is zero.
    bodies[0].vx = -px / solar_mass;
    bodies[0].vy = -py / solar_mass;
    bodies[0].vz = -pz / solar_mass;

    std::println("{:.9f}", energy(bodies));
    for (int i = 0; i < steps; i++) advance(bodies, 0.01);
    std::println("{:.9f}", energy(bodies));
}
