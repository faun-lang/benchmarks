// N-body: simulate the Sun and the four largest planets, a hundredth of a year at a time.
import std;
import math;
import os;

let SOLAR_MASS = 4.0 * PI * PI;
let DAYS_PER_YEAR = 365.24;

struct Body { x: f64, y: f64, z: f64, vx: f64, vy: f64, vz: f64, mass: f64 }

// Velocities in distance per day and masses in solar masses.
fn body(x: f64, y: f64, z: f64, vx: f64, vy: f64, vz: f64, mass: f64) -> Body {
    Body {
        x: x, y: y, z: z,
        vx: vx * DAYS_PER_YEAR, vy: vy * DAYS_PER_YEAR, vz: vz * DAYS_PER_YEAR,
        mass: mass * SOLAR_MASS,
    }
}

fn advance(bodies: Body[:], dt: f64) {
    for i in bodies.len {
        let a .= bodies[i];
        for &b in bodies[i + 1..] {
            let dx = a.x - b.x;
            let dy = a.y - b.y;
            let dz = a.z - b.z;
            let distance = sqrt(dx * dx + dy * dy + dz * dz);
            let magnitude = dt / (distance * distance * distance);
            a.vx -= dx * b.mass * magnitude;
            a.vy -= dy * b.mass * magnitude;
            a.vz -= dz * b.mass * magnitude;
            b.vx += dx * a.mass * magnitude;
            b.vy += dy * a.mass * magnitude;
            b.vz += dz * a.mass * magnitude;
        }
    }
    for &a in bodies {
        a.x += dt * a.vx;
        a.y += dt * a.vy;
        a.z += dt * a.vz;
    }
}

fn energy(bodies: Body[:]) -> f64 {
    var e = 0.0;
    for a, i in bodies {
        e += 0.5 * a.mass * (a.vx * a.vx + a.vy * a.vy + a.vz * a.vz);
        for b in bodies[i + 1..] {
            let dx = a.x - b.x;
            let dy = a.y - b.y;
            let dz = a.z - b.z;
            e -= a.mass * b.mass / sqrt(dx * dx + dy * dy + dz * dz);
        }
    }
    return e;
}

fn print_energy(bodies: Body[:]) {
    var line: u8[>..] = [];
    format_flt(line, energy(bodies), 9);
    print(line);
}

fn main() {
    let steps, ok = parse_int(args()[1]);
    guard ok else { abort("usage: n-body STEPS"); }
    var bodies: Body[5] = [
        body(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0),  // Sun
        body(4.84143144246472090e+00, -1.16032004402742839e+00, -1.03622044471123109e-01,
             1.66007664274403694e-03, 7.69901118419740425e-03, -6.90460016972063023e-05,
             9.54791938424326609e-04),  // Jupiter
        body(8.34336671824457987e+00, 4.12479856412430479e+00, -4.03523417114321381e-01,
             -2.76742510726862411e-03, 4.99852801234917238e-03, 2.30417297573763929e-05,
             2.85885980666130812e-04),  // Saturn
        body(1.28943695621391310e+01, -1.51111514016986312e+01, -2.23307578892655734e-01,
             2.96460137564761618e-03, 2.37847173959480950e-03, -2.96589568540237556e-05,
             4.36624404335156298e-05),  // Uranus
        body(1.53796971148509165e+01, -2.59193146099879641e+01, 1.79258772950371181e-01,
             2.68067772490389322e-03, 1.62824170038242295e-03, -9.51592254519715870e-05,
             5.15138902046611451e-05),  // Neptune
    ];

    // The Sun moves so that the system's momentum is zero.
    var px = 0.0;
    var py = 0.0;
    var pz = 0.0;
    for a in bodies {
        px += a.vx * a.mass;
        py += a.vy * a.mass;
        pz += a.vz * a.mass;
    }
    bodies[0].vx = -px / SOLAR_MASS;
    bodies[0].vy = -py / SOLAR_MASS;
    bodies[0].vz = -pz / SOLAR_MASS;

    print_energy(bodies);
    for i in steps { advance(bodies, 0.01); }
    print_energy(bodies);
}
