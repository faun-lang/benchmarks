// N-body, after the benchmarks game's C program by Christoph Bauer: the Sun
// and the four largest planets, a hundredth of a year at a time.
import std;
import math;
import os;

let SOLAR_MASS = 4.0 * PI * PI;
let DAYS_PER_YEAR = 365.24;

struct Planet { x: f64, y: f64, z: f64, vx: f64, vy: f64, vz: f64, mass: f64 }

fn planet(x: f64, y: f64, z: f64, vx: f64, vy: f64, vz: f64, mass: f64) -> Planet {
    Planet {
        x: x, y: y, z: z,
        vx: vx * DAYS_PER_YEAR, vy: vy * DAYS_PER_YEAR, vz: vz * DAYS_PER_YEAR,
        mass: mass * SOLAR_MASS,
    }
}

fn advance(bodies: Planet[:], dt: f64) {
    for i in bodies.len {
        let b .= bodies[i];
        for &b2 in bodies[i + 1..] {
            let dx = b.x - b2.x;
            let dy = b.y - b2.y;
            let dz = b.z - b2.z;
            let distance = sqrt(dx * dx + dy * dy + dz * dz);
            let mag = dt / (distance * distance * distance);
            b.vx -= dx * b2.mass * mag;
            b.vy -= dy * b2.mass * mag;
            b.vz -= dz * b2.mass * mag;
            b2.vx += dx * b.mass * mag;
            b2.vy += dy * b.mass * mag;
            b2.vz += dz * b.mass * mag;
        }
    }
    for &b in bodies {
        b.x += dt * b.vx;
        b.y += dt * b.vy;
        b.z += dt * b.vz;
    }
}

fn energy(bodies: Planet[:]) -> f64 {
    var e = 0.0;
    for b, i in bodies {
        e += 0.5 * b.mass * (b.vx * b.vx + b.vy * b.vy + b.vz * b.vz);
        for b2 in bodies[i + 1..] {
            let dx = b.x - b2.x;
            let dy = b.y - b2.y;
            let dz = b.z - b2.z;
            e -= (b.mass * b2.mass) / sqrt(dx * dx + dy * dy + dz * dz);
        }
    }
    return e;
}

fn offset_momentum(bodies: Planet[:]) {
    var px = 0.0;
    var py = 0.0;
    var pz = 0.0;
    for b in bodies {
        px += b.vx * b.mass;
        py += b.vy * b.mass;
        pz += b.vz * b.mass;
    }
    bodies[0].vx = -px / SOLAR_MASS;
    bodies[0].vy = -py / SOLAR_MASS;
    bodies[0].vz = -pz / SOLAR_MASS;
}

fn show(e: f64) {
    var line: u8[>..] = [];
    format_flt(line, e, 9);
    print(line);
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: n-body STEPS"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: n-body STEPS"); }
    var bodies: Planet[5] = [
        planet(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0),                  // sun
        planet(4.84143144246472090e+00, -1.16032004402742839e+00,   // jupiter
               -1.03622044471123109e-01, 1.66007664274403694e-03,
               7.69901118419740425e-03, -6.90460016972063023e-05,
               9.54791938424326609e-04),
        planet(8.34336671824457987e+00, 4.12479856412430479e+00,    // saturn
               -4.03523417114321381e-01, -2.76742510726862411e-03,
               4.99852801234917238e-03, 2.30417297573763929e-05,
               2.85885980666130812e-04),
        planet(1.28943695621391310e+01, -1.51111514016986312e+01,   // uranus
               -2.23307578892655734e-01, 2.96460137564761618e-03,
               2.37847173959480950e-03, -2.96589568540237556e-05,
               4.36624404335156298e-05),
        planet(1.53796971148509165e+01, -2.59193146099879641e+01,   // neptune
               1.79258772950371181e-01, 2.68067772490389322e-03,
               1.62824170038242295e-03, -9.51592254519715870e-05,
               5.15138902046611451e-05),
    ];
    offset_momentum(bodies);
    show(energy(bodies));
    for i in n { advance(bodies, 0.01); }
    show(energy(bodies));
}
