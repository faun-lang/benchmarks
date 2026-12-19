// N-body: simulate the Sun and the four largest planets, a hundredth of a year at a time.
const std = @import("std");

const solar_mass = 4 * std.math.pi * std.math.pi;
const days_per_year = 365.24;

const Body = struct {
    x: f64,
    y: f64,
    z: f64,
    vx: f64,
    vy: f64,
    vz: f64,
    mass: f64,

    // Velocities in distance per day and masses in solar masses.
    fn init(x: f64, y: f64, z: f64, vx: f64, vy: f64, vz: f64, mass: f64) Body {
        return .{
            .x = x,
            .y = y,
            .z = z,
            .vx = vx * days_per_year,
            .vy = vy * days_per_year,
            .vz = vz * days_per_year,
            .mass = mass * solar_mass,
        };
    }
};

fn advance(bodies: []Body, dt: f64) void {
    for (bodies, 0..) |*a, i| {
        for (bodies[i + 1 ..]) |*b| {
            const dx = a.x - b.x;
            const dy = a.y - b.y;
            const dz = a.z - b.z;
            const distance = @sqrt(dx * dx + dy * dy + dz * dz);
            const magnitude = dt / (distance * distance * distance);
            a.vx -= dx * b.mass * magnitude;
            a.vy -= dy * b.mass * magnitude;
            a.vz -= dz * b.mass * magnitude;
            b.vx += dx * a.mass * magnitude;
            b.vy += dy * a.mass * magnitude;
            b.vz += dz * a.mass * magnitude;
        }
    }
    for (bodies) |*a| {
        a.x += dt * a.vx;
        a.y += dt * a.vy;
        a.z += dt * a.vz;
    }
}

fn energy(bodies: []const Body) f64 {
    var e: f64 = 0;
    for (bodies, 0..) |a, i| {
        e += 0.5 * a.mass * (a.vx * a.vx + a.vy * a.vy + a.vz * a.vz);
        for (bodies[i + 1 ..]) |b| {
            const dx = a.x - b.x;
            const dy = a.y - b.y;
            const dz = a.z - b.z;
            e -= a.mass * b.mass / @sqrt(dx * dx + dy * dy + dz * dz);
        }
    }
    return e;
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const steps = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    var bodies = [_]Body{
        .init(0, 0, 0, 0, 0, 0, 1), // Sun
        .init(4.84143144246472090e+00, -1.16032004402742839e+00, -1.03622044471123109e-01, 1.66007664274403694e-03, 7.69901118419740425e-03, -6.90460016972063023e-05, 9.54791938424326609e-04), // Jupiter
        .init(8.34336671824457987e+00, 4.12479856412430479e+00, -4.03523417114321381e-01, -2.76742510726862411e-03, 4.99852801234917238e-03, 2.30417297573763929e-05, 2.85885980666130812e-04), // Saturn
        .init(1.28943695621391310e+01, -1.51111514016986312e+01, -2.23307578892655734e-01, 2.96460137564761618e-03, 2.37847173959480950e-03, -2.96589568540237556e-05, 4.36624404335156298e-05), // Uranus
        .init(1.53796971148509165e+01, -2.59193146099879641e+01, 1.79258772950371181e-01, 2.68067772490389322e-03, 1.62824170038242295e-03, -9.51592254519715870e-05, 5.15138902046611451e-05), // Neptune
    };

    // The Sun moves so that the system's momentum is zero.
    var px: f64 = 0;
    var py: f64 = 0;
    var pz: f64 = 0;
    for (bodies) |a| {
        px += a.vx * a.mass;
        py += a.vy * a.mass;
        pz += a.vz * a.mass;
    }
    bodies[0].vx = -px / solar_mass;
    bodies[0].vy = -py / solar_mass;
    bodies[0].vz = -pz / solar_mass;

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("{d:.9}\n", .{energy(&bodies)});
    for (0..steps) |_| advance(&bodies, 0.01);
    try out.print("{d:.9}\n", .{energy(&bodies)});
    try out.flush();
}
