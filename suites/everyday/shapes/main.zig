// Shapes: add up the areas of the shapes described, a line each.

const std = @import("std");

const Shape = union(enum) {
    square: u64,
    rectangle: struct { width: u64, height: u64 },
    triangle: struct { base: u64, height: u64 },

    fn parse(line: []const u8) !Shape {
        var words = std.mem.splitScalar(u8, line, ' ');
        const kind = std.meta.stringToEnum(std.meta.Tag(Shape), words.first()) orelse
            return error.Malformed;
        const shape: Shape = switch (kind) {
            .square => .{ .square = try number(&words) },
            .rectangle => .{ .rectangle = .{ .width = try number(&words), .height = try number(&words) } },
            .triangle => .{ .triangle = .{ .base = try number(&words), .height = try number(&words) } },
        };
        if (words.next() != null) return error.Malformed;
        return shape;
    }

    fn area(shape: Shape) u64 {
        return switch (shape) {
            .square => |side| side * side,
            .rectangle => |r| r.width * r.height,
            .triangle => |t| t.base * t.height / 2,
        };
    }
};

fn number(words: *std.mem.SplitIterator(u8, .scalar)) !u64 {
    return std.fmt.parseInt(u64, words.next() orelse return error.Malformed, 10);
}

pub fn main(init: std.process.Init) !void {
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    var total: u64 = 0;
    var bad: u64 = 0;
    while (try stdin.interface.takeDelimiter('\n')) |line| {
        if (Shape.parse(line)) |shape| total += shape.area() else |_| bad += 1;
    }
    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("total area {d}\nbad lines {d}\n", .{ total, bad });
    try stdout.interface.flush();
}
