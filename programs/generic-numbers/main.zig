// Generic numbers: one polynomial evaluator used with integers, doubles and integers modulo a prime.
const std = @import("std");
const Allocator = std.mem.Allocator;

// A number type is a struct with a `zero`, an `add` and a `mul`, which
// `horner` and `sumAt` call for whatever type they are given.
const Integer = struct {
    value: u64,

    const zero: Integer = .{ .value = 0 };
    fn add(a: Integer, b: Integer) Integer {
        return .{ .value = a.value +% b.value };
    }
    fn mul(a: Integer, b: Integer) Integer {
        return .{ .value = a.value *% b.value };
    }
    fn of(draw: u64) Integer {
        return .{ .value = draw };
    }
};

const Double = struct {
    value: f64,

    const zero: Double = .{ .value = 0 };
    fn add(a: Double, b: Double) Double {
        return .{ .value = a.value + b.value };
    }
    fn mul(a: Double, b: Double) Double {
        return .{ .value = a.value * b.value };
    }
    fn of(draw: u64) Double {
        return .{ .value = @as(f64, @floatFromInt(draw >> 11)) * 0x1p-53 * 2 - 1 };
    }
};

const Modular = struct {
    value: u64,

    const prime = 1000000007;
    const zero: Modular = .{ .value = 0 };
    fn add(a: Modular, b: Modular) Modular {
        return .{ .value = (a.value + b.value) % prime };
    }
    fn mul(a: Modular, b: Modular) Modular {
        return .{ .value = a.value * b.value % prime };
    }
    fn of(draw: u64) Modular {
        return .{ .value = draw % prime };
    }
};

fn horner(comptime T: type, coefficients: []const T, x: T) T {
    var p = T.zero;
    var j = coefficients.len;
    while (j > 0) {
        j -= 1;
        p = p.mul(x).add(coefficients[j]);
    }
    return p;
}

fn sumAt(comptime T: type, coefficients: []const T, points: []const T) T {
    var sum = T.zero;
    for (points) |x| sum = sum.add(horner(T, coefficients, x));
    return sum;
}

fn nextRandom(state: *u64) u64 {
    state.* +%= 0x9e3779b97f4a7c15;
    var z = state.*;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

// The sum at `count` points of the polynomial of degree 63, its
// coefficients and then the points drawn from a fresh generator.
fn evaluate(comptime T: type, gpa: Allocator, count: usize) !T {
    var state: u64 = 0;
    var coefficients: [64]T = undefined;
    for (&coefficients) |*c| c.* = T.of(nextRandom(&state));
    const points = try gpa.alloc(T, count);
    defer gpa.free(points);
    for (points) |*x| x.* = T.of(nextRandom(&state));
    return sumAt(T, &coefficients, points);
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const count = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("integers {}\n", .{(try evaluate(Integer, init.gpa, count)).value});
    try out.print("doubles {d:.9}\n", .{(try evaluate(Double, init.gpa, count)).value});
    try out.print("modular {}\n", .{(try evaluate(Modular, init.gpa, count)).value});
    try out.flush();
}
