// Particles: drop particles under gravity for 200 steps, bouncing each off the floor.
// This repo's Zig, after Goose's bench/goose/particles.goose (Apache-2.0):
// a list of records of floats, changed where they lie. Uses
// ../../../lib/rng/rng.zig.

const std = @import("std");
const rng = @import("rng");

const steps = 200;

const F3 = struct {
    x: f32,
    y: f32,
    z: f32,

    fn add(a: F3, b: F3) F3 {
        return .{ .x = a.x + b.x, .y = a.y + b.y, .z = a.z + b.z };
    }
};

const Particle = struct {
    pos: F3,
    vel: F3,
};

const gravity: F3 = .{ .x = 0, .y = -0.0625, .z = 0 };

fn coordinate(s: u64, shift: u6, k: u64) f32 {
    return @floatFromInt((s >> shift) % k);
}

fn speed(s: u64, shift: u6) f32 {
    return (coordinate(s, shift, 256) - 128) / 16;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);

    var r: rng.Stream = .init(12345);
    const ps = try gpa.alloc(Particle, n);
    defer gpa.free(ps);
    for (ps) |*p| {
        const s = r.take();
        p.* = .{
            .pos = .{ .x = coordinate(s, 0, 1024), .y = coordinate(s, 12, 1024), .z = coordinate(s, 24, 1024) },
            .vel = .{ .x = speed(s, 36), .y = speed(s, 44), .z = speed(s, 52) },
        };
    }
    for (0..steps) |_| {
        for (ps) |*p| {
            p.vel = p.vel.add(gravity);
            p.pos = p.pos.add(p.vel);
            if (p.pos.y < 0) {
                p.pos.y = -p.pos.y;
                p.vel.y = -(p.vel.y * 0.5);
            }
        }
    }
    var total: i64 = 0;
    for (ps) |p| {
        total += @as(i64, @intFromFloat(p.pos.x * 16)) + @as(i64, @intFromFloat(p.pos.y * 16)) + @as(i64, @intFromFloat(p.pos.z * 16));
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n", .{ n, total });
    try stdout.interface.flush();
}
