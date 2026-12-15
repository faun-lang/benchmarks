// Sum: build a flat array of numbers, and scan it eight times.
// This repo's Zig, after Goose's bench/goose/sum.goose (Apache-2.0): the
// control, whose data is flat in every language. Uses ../../../lib/rng/rng.zig.

const std = @import("std");
const rng = @import("rng");

const passes = 8;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);

    var r: rng.Stream = .init(12345);
    const data = try gpa.alloc(i32, n);
    defer gpa.free(data);
    for (data) |*x| x.* = @intCast(r.below(1000));

    var total: i64 = 0;
    for (0..passes) |p| {
        // The `^ p` keeps the passes from collapsing into one multiply.
        for (data) |x| total += x ^ @as(i64, @intCast(p));
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n", .{ data.len, total });
    try stdout.interface.flush();
}
