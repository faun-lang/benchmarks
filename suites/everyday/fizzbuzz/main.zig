const std = @import("std");

fn fizzbuzz(out: *std.Io.Writer, n: u32) !void {
    if (n % 15 == 0) {
        try out.writeAll("FizzBuzz\n");
    } else if (n % 3 == 0) {
        try out.writeAll("Fizz\n");
    } else if (n % 5 == 0) {
        try out.writeAll("Buzz\n");
    } else {
        try out.print("{d}\n", .{n});
    }
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const last = try std.fmt.parseInt(u32, args.next() orelse return error.Usage, 10);
    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    for (1..last + 1) |n| try fizzbuzz(&stdout.interface, @intCast(n));
    try stdout.interface.flush();
}
