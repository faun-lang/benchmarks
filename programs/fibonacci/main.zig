// Fibonacci: find a Fibonacci number by the recursive definition.
const std = @import("std");

fn fibonacci(n: u64) u64 {
    if (n < 2) return n;
    return fibonacci(n - 1) + fibonacci(n - 2);
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u64, args.next() orelse "20", 10);

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\n", .{fibonacci(n)});
    try stdout.interface.flush();
}
