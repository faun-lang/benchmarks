// Raytrace: trace a ray through each pixel of a picture of six shiny spheres over a checkered floor.
import std;
import math;
import os;

// `+` and `-` work on structs of floats element by element.
struct Vec { x: f64, y: f64, z: f64 }

fn scale(a: Vec, k: f64) -> Vec { Vec { a.x * k, a.y * k, a.z * k } }
fn dot(a: Vec, b: Vec) -> f64 { a.x * b.x + a.y * b.y + a.z * b.z }
fn unit(a: Vec) -> Vec { a.scale(1.0 / sqrt(a.dot(a))) }

struct Sphere { center: Vec, radius: f64, color: Vec, reflectance: f64 }

const SPHERES: Sphere[6] = [
    Sphere { Vec { 0.0, 0.0, -4.5 }, 1.0, Vec { 0.90, 0.25, 0.20 }, 0.35 },
    Sphere { Vec { -2.1, -0.2, -5.2 }, 0.8, Vec { 0.20, 0.85, 0.30 }, 0.25 },
    Sphere { Vec { 2.0, 0.1, -5.0 }, 0.9, Vec { 0.20, 0.45, 0.95 }, 0.45 },
    Sphere { Vec { -0.8, 1.2, -6.2 }, 0.7, Vec { 0.95, 0.85, 0.20 }, 0.30 },
    Sphere { Vec { 1.1, -0.4, -3.2 }, 0.45, Vec { 0.85, 0.30, 0.90 }, 0.50 },
    Sphere { Vec { -1.2, -0.55, -3.4 }, 0.35, Vec { 0.25, 0.90, 0.90 }, 0.40 },
];

const LIGHT = Vec { 4.0, 6.0, -1.0 };

struct Hit { distance: f64, normal: Vec, color: Vec, reflectance: f64 }

// How far along the ray from `from` in direction `dir` it meets the sphere, or infinity.
fn meet(s: Sphere, from: Vec, dir: Vec) -> f64 {
    let offset = from - s.center;
    let b = offset.dot(dir);
    let d = b * b - (offset.dot(offset) - s.radius * s.radius);
    if d <= 0.0 { return INF; }
    var t = -b - sqrt(d);
    if t < 1e-4 { t = -b + sqrt(d); }
    return if t < 1e-4 { INF } else { t };
}

fn nearest(from: Vec, dir: Vec) -> Hit {
    var hit = Hit { distance: INF, .. };
    for s in SPHERES {
        let t = s.meet(from, dir);
        if t < hit.distance {
            let normal = (from + dir.scale(t) - s.center).scale(1.0 / s.radius);
            hit = Hit { t, normal, s.color, s.reflectance };
        }
    }
    let t = (-1.0 - from.y) / dir.y;
    if dir.y < 0.0 && t < hit.distance {
        let p = from + dir.scale(t);
        let odd = (floor(p.x) + floor(p.z)) as i64 % 2 != 0;
        let color = if odd { Vec { 0.85, 0.85, 0.85 } } else { Vec { 0.20, 0.22, 0.26 } };
        hit = Hit { t, Vec { 0.0, 1.0, 0.0 }, color, 0.2 };
    }
    return hit;
}

fn shadowed(from: Vec, dir: Vec, distance: f64) -> bool {
    for s in SPHERES {
        if s.meet(from, dir) < distance { return true; }
    }
    return false;
}

fn trace(start: Vec, direction: Vec) -> Vec {
    var from = start;
    var dir = direction;
    var color = Vec { 0.0, 0.0, 0.0 };
    var weight = 1.0;
    for bounce in 4 {
        let hit = nearest(from, dir);
        if hit.distance == INF {
            let sky = 0.5 * (dir.y + 1.0);
            let blue = Vec { 0.15 + 0.35 * sky, 0.25 + 0.45 * sky, 0.45 + 0.50 * sky };
            return color + blue.scale(weight);
        }
        let n = hit.normal;
        from = from + dir.scale(hit.distance) + n.scale(1e-4);
        let to_light = LIGHT - from;
        let distance = sqrt(to_light.dot(to_light));
        let towards = to_light.scale(1.0 / distance);
        var diffuse = 0.0;
        var highlight = 0.0;
        if n.dot(towards) > 0.0 && !shadowed(from, towards, distance) {
            diffuse = n.dot(towards);
            var h = n.dot((towards - dir).unit());
            if h > 0.0 {
                for i in 5 { h *= h; }
                highlight = 0.6 * h;
            }
        }
        let lit = hit.color.scale(0.14 + 0.86 * diffuse) + Vec { highlight, highlight, highlight };
        color = color + lit.scale(weight * (1.0 - hit.reflectance));
        weight *= hit.reflectance;
        dir = (dir - n.scale(2.0 * dir.dot(n))).unit();
    }
    return color;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: raytrace SIZE"); }
    let size = n as f64;
    let camera = Vec { 0.0, 0.35, 1.2 };
    var sum = Vec { 0.0, 0.0, 0.0 };
    for y in n {
        for x in n {
            let pixel = Vec { 2.0 * (x + 0.5) / size - 1.0, 1.0 - 2.0 * (y + 0.5) / size, -1.6 };
            let c = trace(camera, pixel.unit());
            sum = sum + Vec { min(max(c.x, 0.0), 1.0), min(max(c.y, 0.0), 1.0), min(max(c.z, 0.0), 1.0) };
        }
    }
    let pixels = size * size;
    var line: u8[>..] = [];
    format_flt(line, sum.x / pixels, 6);
    line.push(' ');
    format_flt(line, sum.y / pixels, 6);
    line.push(' ');
    format_flt(line, sum.z / pixels, 6);
    print(line);
}
