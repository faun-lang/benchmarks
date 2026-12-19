// Calculator: work out lines such as `let x = 2; x * (3 + 4)`.

const std = @import("std");

const Problem = error{ Malformed, UnknownName, OutOfMemory };

const Parser = struct {
    rest: []const u8,
    names: *std.StringHashMap(i64),

    fn accept(parser: *Parser, text: []const u8) bool {
        parser.rest = std.mem.trimStart(u8, parser.rest, " ");
        if (!std.mem.startsWith(u8, parser.rest, text)) return false;
        parser.rest = parser.rest[text.len..];
        return true;
    }

    fn expect(parser: *Parser, text: []const u8) Problem!void {
        if (!parser.accept(text)) return error.Malformed;
    }

    fn takeWhile(parser: *Parser, comptime matches: fn (u8) bool) []const u8 {
        var end: usize = 0;
        while (end < parser.rest.len and matches(parser.rest[end])) end += 1;
        const taken = parser.rest[0..end];
        parser.rest = parser.rest[end..];
        return taken;
    }

    fn line(parser: *Parser) Problem!i64 {
        while (parser.accept("let ")) {
            const name = parser.takeWhile(std.ascii.isAlphabetic);
            try parser.expect("=");
            const value = try parser.sum();
            try parser.expect(";");
            try parser.names.put(name, value);
        }
        const value = try parser.sum();
        if (parser.rest.len != 0) return error.Malformed;
        return value;
    }

    fn sum(parser: *Parser) Problem!i64 {
        var total = try parser.product();
        while (true) {
            if (parser.accept("+")) {
                total += try parser.product();
            } else if (parser.accept("-")) {
                total -= try parser.product();
            } else {
                return total;
            }
        }
    }

    fn product(parser: *Parser) Problem!i64 {
        var total = try parser.atom();
        while (parser.accept("*")) total *= try parser.atom();
        return total;
    }

    fn atom(parser: *Parser) Problem!i64 {
        if (parser.accept("(")) {
            const value = try parser.sum();
            try parser.expect(")");
            return value;
        }
        const digits = parser.takeWhile(std.ascii.isDigit);
        if (digits.len != 0) return std.fmt.parseInt(i64, digits, 10) catch error.Malformed;
        const name = parser.takeWhile(std.ascii.isAlphabetic);
        if (name.len == 0) return error.Malformed;
        return parser.names.get(name) orelse error.UnknownName;
    }
};

pub fn main(init: std.process.Init) !void {
    var names: std.StringHashMap(i64) = .init(init.gpa);
    defer names.deinit();
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    while (try stdin.interface.takeDelimiter('\n')) |line| {
        names.clearRetainingCapacity();
        var parser: Parser = .{ .rest = line, .names = &names };
        if (parser.line()) |value| {
            try out.print("{d}\n", .{value});
        } else |err| switch (err) {
            error.Malformed, error.UnknownName => try out.writeAll("error\n"),
            error.OutOfMemory => return err,
        }
    }
    try out.flush();
}
