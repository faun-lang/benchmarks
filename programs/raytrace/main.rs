// Raytrace: trace a ray through each pixel of a picture of six shiny spheres over a checkered floor.
use std::ops::{Add, Mul, Sub};

#[derive(Clone, Copy)]
struct Vec3 {
    x: f64,
    y: f64,
    z: f64,
}

const fn vec3(x: f64, y: f64, z: f64) -> Vec3 {
    Vec3 { x, y, z }
}

impl Add for Vec3 {
    type Output = Vec3;
    fn add(self, o: Vec3) -> Vec3 {
        vec3(self.x + o.x, self.y + o.y, self.z + o.z)
    }
}

impl Sub for Vec3 {
    type Output = Vec3;
    fn sub(self, o: Vec3) -> Vec3 {
        vec3(self.x - o.x, self.y - o.y, self.z - o.z)
    }
}

impl Mul<f64> for Vec3 {
    type Output = Vec3;
    fn mul(self, k: f64) -> Vec3 {
        vec3(self.x * k, self.y * k, self.z * k)
    }
}

impl Vec3 {
    fn dot(self, o: Vec3) -> f64 {
        self.x * o.x + self.y * o.y + self.z * o.z
    }

    fn unit(self) -> Vec3 {
        self * (1.0 / self.dot(self).sqrt())
    }
}

struct Sphere {
    center: Vec3,
    radius: f64,
    color: Vec3,
    reflectance: f64,
}

const fn sphere(center: Vec3, radius: f64, color: Vec3, reflectance: f64) -> Sphere {
    Sphere {
        center,
        radius,
        color,
        reflectance,
    }
}

const SPHERES: [Sphere; 6] = [
    sphere(vec3(0.0, 0.0, -4.5), 1.0, vec3(0.90, 0.25, 0.20), 0.35),
    sphere(vec3(-2.1, -0.2, -5.2), 0.8, vec3(0.20, 0.85, 0.30), 0.25),
    sphere(vec3(2.0, 0.1, -5.0), 0.9, vec3(0.20, 0.45, 0.95), 0.45),
    sphere(vec3(-0.8, 1.2, -6.2), 0.7, vec3(0.95, 0.85, 0.20), 0.30),
    sphere(vec3(1.1, -0.4, -3.2), 0.45, vec3(0.85, 0.30, 0.90), 0.50),
    sphere(vec3(-1.2, -0.55, -3.4), 0.35, vec3(0.25, 0.90, 0.90), 0.40),
];

const LIGHT: Vec3 = vec3(4.0, 6.0, -1.0);

struct Hit {
    distance: f64,
    normal: Vec3,
    color: Vec3,
    reflectance: f64,
}

impl Sphere {
    /// How far along the ray from `from` in direction `dir` it meets the sphere, if it does.
    fn meet(&self, from: Vec3, dir: Vec3) -> Option<f64> {
        let offset = from - self.center;
        let b = offset.dot(dir);
        let d = b * b - (offset.dot(offset) - self.radius * self.radius);
        if d <= 0.0 {
            return None;
        }
        let mut t = -b - d.sqrt();
        if t < 1e-4 {
            t = -b + d.sqrt();
        }
        (t >= 1e-4).then_some(t)
    }
}

fn nearest(from: Vec3, dir: Vec3) -> Option<Hit> {
    let mut hit: Option<Hit> = None;
    for s in &SPHERES {
        if let Some(t) = s.meet(from, dir) {
            if hit.as_ref().is_none_or(|hit| t < hit.distance) {
                let normal = (from + dir * t - s.center) * (1.0 / s.radius);
                hit = Some(Hit {
                    distance: t,
                    normal,
                    color: s.color,
                    reflectance: s.reflectance,
                });
            }
        }
    }
    let t = (-1.0 - from.y) / dir.y;
    if dir.y < 0.0 && hit.as_ref().is_none_or(|hit| t < hit.distance) {
        let p = from + dir * t;
        let odd = (p.x.floor() + p.z.floor()) as i64 % 2 != 0;
        let color = if odd {
            vec3(0.85, 0.85, 0.85)
        } else {
            vec3(0.20, 0.22, 0.26)
        };
        hit = Some(Hit {
            distance: t,
            normal: vec3(0.0, 1.0, 0.0),
            color,
            reflectance: 0.2,
        });
    }
    hit
}

fn shadowed(from: Vec3, dir: Vec3, distance: f64) -> bool {
    SPHERES
        .iter()
        .any(|s| s.meet(from, dir).is_some_and(|t| t < distance))
}

fn trace(mut from: Vec3, mut dir: Vec3) -> Vec3 {
    let mut color = vec3(0.0, 0.0, 0.0);
    let mut weight = 1.0;
    for _ in 0..4 {
        let Some(hit) = nearest(from, dir) else {
            let sky = 0.5 * (dir.y + 1.0);
            let blue = vec3(0.15 + 0.35 * sky, 0.25 + 0.45 * sky, 0.45 + 0.50 * sky);
            return color + blue * weight;
        };
        let n = hit.normal;
        from = from + dir * hit.distance + n * 1e-4;
        let to_light = LIGHT - from;
        let distance = to_light.dot(to_light).sqrt();
        let towards = to_light * (1.0 / distance);
        let (mut diffuse, mut highlight) = (0.0, 0.0);
        if n.dot(towards) > 0.0 && !shadowed(from, towards, distance) {
            diffuse = n.dot(towards);
            let mut h = n.dot((towards - dir).unit());
            if h > 0.0 {
                for _ in 0..5 {
                    h *= h;
                }
                highlight = 0.6 * h;
            }
        }
        let lit = hit.color * (0.14 + 0.86 * diffuse) + vec3(highlight, highlight, highlight);
        color = color + lit * (weight * (1.0 - hit.reflectance));
        weight *= hit.reflectance;
        dir = (dir - n * (2.0 * dir.dot(n))).unit();
    }
    color
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(512);
    let size = n as f64;
    let camera = vec3(0.0, 0.35, 1.2);
    let mut sum = vec3(0.0, 0.0, 0.0);
    for y in 0..n {
        for x in 0..n {
            let pixel = vec3(
                2.0 * (x as f64 + 0.5) / size - 1.0,
                1.0 - 2.0 * (y as f64 + 0.5) / size,
                -1.6,
            );
            let c = trace(camera, pixel.unit());
            sum = sum
                + vec3(
                    c.x.clamp(0.0, 1.0),
                    c.y.clamp(0.0, 1.0),
                    c.z.clamp(0.0, 1.0),
                );
        }
    }
    let pixels = size * size;
    println!(
        "{:.6} {:.6} {:.6}",
        sum.x / pixels,
        sum.y / pixels,
        sum.z / pixels
    );
}
