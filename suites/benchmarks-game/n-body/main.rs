// N-body: the orbits of the Jovian planets under a symplectic integrator.

use std::f64::consts::PI;
use std::ops::{Add, AddAssign, Mul, Sub, SubAssign};

#[derive(Clone, Copy)]
struct Vec3 {
    x: f64,
    y: f64,
    z: f64,
}

const fn vec3(x: f64, y: f64, z: f64) -> Vec3 {
    Vec3 { x, y, z }
}

impl Vec3 {
    const ZERO: Vec3 = vec3(0.0, 0.0, 0.0);

    fn dot(self, other: Vec3) -> f64 {
        self.x * other.x + self.y * other.y + self.z * other.z
    }
}

impl Add for Vec3 {
    type Output = Vec3;
    fn add(self, other: Vec3) -> Vec3 {
        vec3(self.x + other.x, self.y + other.y, self.z + other.z)
    }
}

impl Sub for Vec3 {
    type Output = Vec3;
    fn sub(self, other: Vec3) -> Vec3 {
        vec3(self.x - other.x, self.y - other.y, self.z - other.z)
    }
}

impl Mul<f64> for Vec3 {
    type Output = Vec3;
    fn mul(self, k: f64) -> Vec3 {
        vec3(self.x * k, self.y * k, self.z * k)
    }
}

impl AddAssign for Vec3 {
    fn add_assign(&mut self, other: Vec3) {
        *self = *self + other;
    }
}

impl SubAssign for Vec3 {
    fn sub_assign(&mut self, other: Vec3) {
        *self = *self - other;
    }
}

struct Body {
    position: Vec3,
    velocity: Vec3,
    mass: f64,
}

const SOLAR_MASS: f64 = 4.0 * PI * PI;
const DAYS_PER_YEAR: f64 = 365.24;

fn bodies() -> [Body; 5] {
    let planet = |position, velocity: Vec3, mass| Body {
        position,
        velocity: velocity * DAYS_PER_YEAR,
        mass: mass * SOLAR_MASS,
    };
    [
        // Sun
        planet(Vec3::ZERO, Vec3::ZERO, 1.0),
        // Jupiter
        planet(
            vec3(
                4.84143144246472090e+00,
                -1.16032004402742839e+00,
                -1.03622044471123109e-01,
            ),
            vec3(
                1.66007664274403694e-03,
                7.69901118419740425e-03,
                -6.90460016972063023e-05,
            ),
            9.54791938424326609e-04,
        ),
        // Saturn
        planet(
            vec3(
                8.34336671824457987e+00,
                4.12479856412430479e+00,
                -4.03523417114321381e-01,
            ),
            vec3(
                -2.76742510726862411e-03,
                4.99852801234917238e-03,
                2.30417297573763929e-05,
            ),
            2.85885980666130812e-04,
        ),
        // Uranus
        planet(
            vec3(
                1.28943695621391310e+01,
                -1.51111514016986312e+01,
                -2.23307578892655734e-01,
            ),
            vec3(
                2.96460137564761618e-03,
                2.37847173959480950e-03,
                -2.96589568540237556e-05,
            ),
            4.36624404335156298e-05,
        ),
        // Neptune
        planet(
            vec3(
                1.53796971148509165e+01,
                -2.59193146099879641e+01,
                1.79258772950371181e-01,
            ),
            vec3(
                2.68067772490389322e-03,
                1.62824170038242295e-03,
                -9.51592254519715870e-05,
            ),
            5.15138902046611451e-05,
        ),
    ]
}

fn offset_momentum(bodies: &mut [Body]) {
    let momentum = bodies
        .iter()
        .fold(Vec3::ZERO, |sum, body| sum + body.velocity * body.mass);
    bodies[0].velocity = momentum * (-1.0 / SOLAR_MASS);
}

fn advance(bodies: &mut [Body], dt: f64) {
    for i in 0..bodies.len() {
        let (head, rest) = bodies[i..].split_first_mut().unwrap();
        for other in rest {
            let d = head.position - other.position;
            let distance_squared = d.dot(d);
            let magnitude = dt / (distance_squared * distance_squared.sqrt());
            head.velocity -= d * (other.mass * magnitude);
            other.velocity += d * (head.mass * magnitude);
        }
    }
    for body in bodies {
        body.position += body.velocity * dt;
    }
}

fn energy(bodies: &[Body]) -> f64 {
    let mut energy = 0.0;
    for (i, body) in bodies.iter().enumerate() {
        energy += 0.5 * body.mass * body.velocity.dot(body.velocity);
        for other in &bodies[i + 1..] {
            let d = body.position - other.position;
            energy -= body.mass * other.mass / d.dot(d).sqrt();
        }
    }
    energy
}

fn main() {
    let steps: u32 = std::env::args()
        .nth(1)
        .and_then(|n| n.parse().ok())
        .expect("usage: n-body STEPS");
    let mut bodies = bodies();
    offset_momentum(&mut bodies);
    println!("{:.9}", energy(&bodies));
    for _ in 0..steps {
        advance(&mut bodies, 0.01);
    }
    println!("{:.9}", energy(&bodies));
}
