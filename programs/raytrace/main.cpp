// Raytrace: trace a ray through each pixel of a picture of six shiny spheres over a checkered floor.
#include <algorithm>
#include <array>
#include <cmath>
#include <limits>
#include <print>
#include <string>

struct Vec {
    double x, y, z;
};

Vec operator+(Vec a, Vec b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
Vec operator-(Vec a, Vec b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
Vec operator*(Vec a, double k) { return {a.x * k, a.y * k, a.z * k}; }
double dot(Vec a, Vec b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
Vec unit(Vec a) { return a * (1 / std::sqrt(dot(a, a))); }

struct Sphere {
    Vec center;
    double radius;
    Vec color;
    double reflectance;
};

constexpr std::array<Sphere, 6> spheres{{
    {{0.0, 0.0, -4.5}, 1.0, {0.90, 0.25, 0.20}, 0.35},
    {{-2.1, -0.2, -5.2}, 0.8, {0.20, 0.85, 0.30}, 0.25},
    {{2.0, 0.1, -5.0}, 0.9, {0.20, 0.45, 0.95}, 0.45},
    {{-0.8, 1.2, -6.2}, 0.7, {0.95, 0.85, 0.20}, 0.30},
    {{1.1, -0.4, -3.2}, 0.45, {0.85, 0.30, 0.90}, 0.50},
    {{-1.2, -0.55, -3.4}, 0.35, {0.25, 0.90, 0.90}, 0.40},
}};

constexpr Vec light{4.0, 6.0, -1.0};

constexpr double infinity = std::numeric_limits<double>::infinity();

struct Hit {
    double distance = infinity;
    Vec normal, color;
    double reflectance;
};

// How far along the ray from `from` in direction `dir` it meets the sphere, or infinity.
double meet(const Sphere& s, Vec from, Vec dir) {
    Vec offset = from - s.center;
    double b = dot(offset, dir);
    double d = b * b - (dot(offset, offset) - s.radius * s.radius);
    if (d <= 0) return infinity;
    double t = -b - std::sqrt(d);
    if (t < 1e-4) t = -b + std::sqrt(d);
    return t < 1e-4 ? infinity : t;
}

Hit nearest(Vec from, Vec dir) {
    Hit hit;
    for (const Sphere& s : spheres) {
        double t = meet(s, from, dir);
        if (t < hit.distance) hit = {t, (from + dir * t - s.center) * (1 / s.radius), s.color, s.reflectance};
    }
    double t = (-1 - from.y) / dir.y;
    if (dir.y < 0 && t < hit.distance) {
        Vec p = from + dir * t;
        bool odd = long(std::floor(p.x) + std::floor(p.z)) % 2 != 0;
        Vec color = odd ? Vec{0.85, 0.85, 0.85} : Vec{0.20, 0.22, 0.26};
        hit = {t, {0, 1, 0}, color, 0.2};
    }
    return hit;
}

bool shadowed(Vec from, Vec dir, double distance) {
    return std::ranges::any_of(spheres, [&](const Sphere& s) { return meet(s, from, dir) < distance; });
}

Vec trace(Vec from, Vec dir) {
    Vec color{0, 0, 0};
    double weight = 1;
    for (int bounce = 0; bounce < 4; bounce++) {
        Hit hit = nearest(from, dir);
        if (hit.distance == infinity) {
            double sky = 0.5 * (dir.y + 1);
            Vec blue{0.15 + 0.35 * sky, 0.25 + 0.45 * sky, 0.45 + 0.50 * sky};
            return color + blue * weight;
        }
        Vec n = hit.normal;
        from = from + dir * hit.distance + n * 1e-4;
        Vec to_light = light - from;
        double distance = std::sqrt(dot(to_light, to_light));
        Vec towards = to_light * (1 / distance);
        double diffuse = 0, highlight = 0;
        if (dot(n, towards) > 0 && !shadowed(from, towards, distance)) {
            diffuse = dot(n, towards);
            double h = dot(n, unit(towards - dir));
            if (h > 0) {
                for (int i = 0; i < 5; i++) h *= h;
                highlight = 0.6 * h;
            }
        }
        Vec lit = hit.color * (0.14 + 0.86 * diffuse) + Vec{highlight, highlight, highlight};
        color = color + lit * (weight * (1 - hit.reflectance));
        weight *= hit.reflectance;
        dir = unit(dir - n * (2 * dot(dir, n)));
    }
    return color;
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::stoi(argv[1]) : 512;
    Vec camera{0.0, 0.35, 1.2};
    Vec sum{0, 0, 0};
    for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
            Vec pixel{2 * (x + 0.5) / n - 1, 1 - 2 * (y + 0.5) / n, -1.6};
            Vec c = trace(camera, unit(pixel));
            sum = sum + Vec{std::clamp(c.x, 0.0, 1.0), std::clamp(c.y, 0.0, 1.0), std::clamp(c.z, 0.0, 1.0)};
        }
    }
    double pixels = double(n) * n;
    std::println("{:.6f} {:.6f} {:.6f}", sum.x / pixels, sum.y / pixels, sum.z / pixels);
}
