// Sort shapes: sort random, repetitive, ascending and descending numbers with the library's sort.
const std = @import("std");

const Shape = enum { random, duplicates, ascending, descending };

fn fill(numbers: []u64, shape: Shape) void {
    var seed: u64 = 42;
    for (numbers, 0..) |*number, i| {
        seed = seed * 48271 % 2147483647;
        number.* = switch (shape) {
            .random => seed,
            .duplicates => seed % 7,
            .ascending => i,
            .descending => numbers.len - i,
        };
    }
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const numbers = try init.gpa.alloc(u64, n);
    defer init.gpa.free(numbers);
    for ([_]Shape{ .random, .duplicates, .ascending, .descending }) |shape| {
        fill(numbers, shape);
        std.mem.sortUnstable(u64, numbers, {}, std.sort.asc(u64));
        var checksum: u64 = 0;
        for (numbers, 1..) |x, i| checksum +%= x *% i;
        try stdout.interface.print("{}\n", .{checksum});
    }
    try stdout.interface.flush();
}
