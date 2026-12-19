// Dynamic dispatch: send numbers through stages known only at run time.

const std = @import("std");

// A stage is its code, found through a pointer, and its number.
const Stage = struct {
    apply: *const fn (value: u64, n: u64) u64,
    n: u64,

    fn add(value: u64, n: u64) u64 {
        return value +% n;
    }
    fn multiply(value: u64, n: u64) u64 {
        return value *% n;
    }
    fn xor(value: u64, n: u64) u64 {
        return value ^ n;
    }
    fn remainder(value: u64, n: u64) u64 {
        return value % n;
    }

    fn parse(line: []const u8) !Stage {
        var words = std.mem.splitScalar(u8, line, ' ');
        const name = words.first();
        const n = try std.fmt.parseInt(u64, words.next() orelse return error.Malformed, 10);
        const Name = enum { add, multiply, xor, remainder };
        const apply: *const fn (u64, u64) u64 = switch (std.meta.stringToEnum(Name, name) orelse
            return error.UnknownStage) {
            .add => add,
            .multiply => multiply,
            .xor => xor,
            .remainder => remainder,
        };
        return .{ .apply = apply, .n = n };
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const count = try std.fmt.parseInt(u64, args.next() orelse return error.Usage, 10);

    var stages: std.ArrayList(Stage) = .empty;
    defer stages.deinit(gpa);
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    while (try stdin.interface.takeDelimiter('\n')) |line| {
        try stages.append(gpa, try Stage.parse(line));
    }

    var sum: u64 = 0;
    for (0..count) |number| {
        var value: u64 = number;
        for (stages.items) |stage| value = stage.apply(value, stage.n);
        sum +%= value;
    }
    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n", .{sum});
    try stdout.interface.flush();
}
