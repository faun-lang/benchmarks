// Raytrace: trace a ray through each pixel of a picture of six shiny spheres over a checkered floor.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    double x, y, z;
} Vec;

static Vec add(Vec a, Vec b) { return (Vec){a.x + b.x, a.y + b.y, a.z + b.z}; }
static Vec sub(Vec a, Vec b) { return (Vec){a.x - b.x, a.y - b.y, a.z - b.z}; }
static Vec scale(Vec a, double k) { return (Vec){a.x * k, a.y * k, a.z * k}; }
static double dot(Vec a, Vec b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static Vec unit(Vec a) { return scale(a, 1 / sqrt(dot(a, a))); }

typedef struct {
    Vec center;
    double radius;
    Vec color;
    double reflectance;
} Sphere;

static const Sphere spheres[] = {
    {{0.0, 0.0, -4.5}, 1.0, {0.90, 0.25, 0.20}, 0.35},
    {{-2.1, -0.2, -5.2}, 0.8, {0.20, 0.85, 0.30}, 0.25},
    {{2.0, 0.1, -5.0}, 0.9, {0.20, 0.45, 0.95}, 0.45},
    {{-0.8, 1.2, -6.2}, 0.7, {0.95, 0.85, 0.20}, 0.30},
    {{1.1, -0.4, -3.2}, 0.45, {0.85, 0.30, 0.90}, 0.50},
    {{-1.2, -0.55, -3.4}, 0.35, {0.25, 0.90, 0.90}, 0.40},
};

static const Vec light = {4.0, 6.0, -1.0};

typedef struct {
    double distance;
    Vec normal, color;
    double reflectance;
} Hit;

// How far along the ray from `from` in direction `dir` it meets the sphere, or infinity.
static double meet(const Sphere *s, Vec from, Vec dir) {
    Vec offset = sub(from, s->center);
    double b = dot(offset, dir);
    double d = b * b - (dot(offset, offset) - s->radius * s->radius);
    if (d <= 0) return INFINITY;
    double t = -b - sqrt(d);
    if (t < 1e-4) t = -b + sqrt(d);
    return t < 1e-4 ? INFINITY : t;
}

static Hit nearest(Vec from, Vec dir) {
    Hit hit = {.distance = INFINITY};
    for (int i = 0; i < 6; i++) {
        const Sphere *s = &spheres[i];
        double t = meet(s, from, dir);
        if (t < hit.distance) {
            Vec normal = scale(sub(add(from, scale(dir, t)), s->center), 1 / s->radius);
            hit = (Hit){t, normal, s->color, s->reflectance};
        }
    }
    double t = (-1 - from.y) / dir.y;
    if (dir.y < 0 && t < hit.distance) {
        Vec p = add(from, scale(dir, t));
        int odd = (long)(floor(p.x) + floor(p.z)) % 2 != 0;
        Vec color = odd ? (Vec){0.85, 0.85, 0.85} : (Vec){0.20, 0.22, 0.26};
        hit = (Hit){t, {0, 1, 0}, color, 0.2};
    }
    return hit;
}

static int shadowed(Vec from, Vec dir, double distance) {
    for (int i = 0; i < 6; i++)
        if (meet(&spheres[i], from, dir) < distance) return 1;
    return 0;
}

static Vec trace(Vec from, Vec dir) {
    Vec color = {0, 0, 0};
    double weight = 1;
    for (int bounce = 0; bounce < 4; bounce++) {
        Hit hit = nearest(from, dir);
        if (hit.distance == INFINITY) {
            double sky = 0.5 * (dir.y + 1);
            Vec blue = {0.15 + 0.35 * sky, 0.25 + 0.45 * sky, 0.45 + 0.50 * sky};
            return add(color, scale(blue, weight));
        }
        Vec n = hit.normal;
        from = add(add(from, scale(dir, hit.distance)), scale(n, 1e-4));
        Vec to_light = sub(light, from);
        double distance = sqrt(dot(to_light, to_light));
        Vec towards = scale(to_light, 1 / distance);
        double diffuse = 0, highlight = 0;
        if (dot(n, towards) > 0 && !shadowed(from, towards, distance)) {
            diffuse = dot(n, towards);
            double h = dot(n, unit(sub(towards, dir)));
            if (h > 0) {
                for (int i = 0; i < 5; i++) h *= h;
                highlight = 0.6 * h;
            }
        }
        Vec lit = add(scale(hit.color, 0.14 + 0.86 * diffuse), (Vec){highlight, highlight, highlight});
        color = add(color, scale(lit, weight * (1 - hit.reflectance)));
        weight *= hit.reflectance;
        dir = unit(sub(dir, scale(n, 2 * dot(dir, n))));
    }
    return color;
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 512;
    Vec camera = {0.0, 0.35, 1.2};
    Vec sum = {0, 0, 0};
    for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
            Vec pixel = {2 * (x + 0.5) / n - 1, 1 - 2 * (y + 0.5) / n, -1.6};
            Vec c = trace(camera, unit(pixel));
            sum = add(sum, (Vec){fmin(fmax(c.x, 0), 1), fmin(fmax(c.y, 0), 1), fmin(fmax(c.z, 0), 1)});
        }
    }
    double pixels = (double)n * n;
    printf("%.6f %.6f %.6f\n", sum.x / pixels, sum.y / pixels, sum.z / pixels);
}
