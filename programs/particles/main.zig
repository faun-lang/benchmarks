// Particles: drop particles under gravity, bouncing each off the floor.
const std = @import("std");

const steps = 1000;

const Particle = struct {
    x: f64,
    y: f64,
    z: f64,
    vx: f64,
    vy: f64,
    vz: f64,
};

const SplitMix64 = struct {
    state: u64,

    fn next(s: *SplitMix64) u64 {
        s.state +%= 0x9e3779b97f4a7c15;
        var z = s.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }
};

fn place(bits: u64) f64 {
    return @floatFromInt(bits & 1023);
}

fn speed(bits: u64) f64 {
    return (@as(f64, @floatFromInt(bits & 255)) - 128) / 16;
}

fn sixteenths(value: f64) i64 {
    return @intFromFloat(value * 16);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    var random: SplitMix64 = .{ .state = 42 };
    const particles = try gpa.alloc(Particle, n);
    defer gpa.free(particles);
    for (particles) |*p| {
        const r = random.next();
        p.* = .{
            .x = place(r),
            .y = place(r >> 10),
            .z = place(r >> 20),
            .vx = speed(r >> 30),
            .vy = speed(r >> 38),
            .vz = speed(r >> 46),
        };
    }

    for (0..steps) |_| {
        for (particles) |*p| {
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

    var places: i64 = 0;
    var speeds: i64 = 0;
    for (particles) |p| {
        places += sixteenths(p.x) + sixteenths(p.y) + sixteenths(p.z);
        speeds += sixteenths(p.vx) + sixteenths(p.vy) + sixteenths(p.vz);
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ places, speeds });
    try stdout.interface.flush();
}
