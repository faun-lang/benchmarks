// Json: parse a JSON document again and again into a tree of values.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Value = union(enum) {
    null,
    bool: bool,
    number: i64,
    string: []u8,
    array: std.ArrayList(Value),
    object: std.ArrayList(Member),

    fn deinit(value: *Value, gpa: Allocator) void {
        switch (value.*) {
            .string => |string| gpa.free(string),
            .array => |*items| {
                for (items.items) |*item| item.deinit(gpa);
                items.deinit(gpa);
            },
            .object => |*members| {
                for (members.items) |*member| {
                    gpa.free(member.name);
                    member.value.deinit(gpa);
                }
                members.deinit(gpa);
            },
            else => {},
        }
    }
};

const Member = struct { name: []u8, value: Value };

const Error = error{ Malformed, OutOfMemory };

const Parser = struct {
    gpa: Allocator,
    text: []const u8,
    at: usize = 0,

    // The next byte that is not a space, 0 at the end.
    fn peek(p: *Parser) u8 {
        while (p.at < p.text.len) : (p.at += 1) {
            switch (p.text[p.at]) {
                ' ', '\n', '\r', '\t' => {},
                else => |byte| return byte,
            }
        }
        return 0;
    }

    fn accept(p: *Parser, byte: u8) bool {
        if (p.peek() != byte) return false;
        p.at += 1;
        return true;
    }

    fn expect(p: *Parser, byte: u8) Error!void {
        if (!p.accept(byte)) return error.Malformed;
    }

    fn literal(p: *Parser, word: []const u8, result: Value) Error!Value {
        if (!std.mem.startsWith(u8, p.text[p.at..], word)) return error.Malformed;
        p.at += word.len;
        return result;
    }

    fn string(p: *Parser) Error![]u8 {
        try p.expect('"');
        const length = std.mem.indexOfScalar(u8, p.text[p.at..], '"') orelse return error.Malformed;
        defer p.at += length + 1;
        return p.gpa.dupe(u8, p.text[p.at..][0..length]);
    }

    fn value(p: *Parser) Error!Value {
        switch (p.peek()) {
            'n' => return p.literal("null", .null),
            't' => return p.literal("true", .{ .bool = true }),
            'f' => return p.literal("false", .{ .bool = false }),
            '"' => return .{ .string = try p.string() },
            '[' => {
                p.at += 1;
                var items: std.ArrayList(Value) = .empty;
                if (p.peek() != ']') {
                    while (true) {
                        try items.append(p.gpa, try p.value());
                        if (!p.accept(',')) break;
                    }
                }
                try p.expect(']');
                return .{ .array = items };
            },
            '{' => {
                p.at += 1;
                var members: std.ArrayList(Member) = .empty;
                if (p.peek() != '}') {
                    while (true) {
                        const name = try p.string();
                        try p.expect(':');
                        try members.append(p.gpa, .{ .name = name, .value = try p.value() });
                        if (!p.accept(',')) break;
                    }
                }
                try p.expect('}');
                return .{ .object = members };
            },
            else => {
                const start = p.at;
                while (p.at < p.text.len and (p.text[p.at] == '-' or std.ascii.isDigit(p.text[p.at]))) p.at += 1;
                const number = std.fmt.parseInt(i64, p.text[start..p.at], 10) catch return error.Malformed;
                return .{ .number = number };
            },
        }
    }
};

fn parse(gpa: Allocator, text: []const u8) Error!Value {
    var p: Parser = .{ .gpa = gpa, .text = text };
    const value = try p.value();
    if (p.peek() != 0) return error.Malformed;
    return value;
}

const Totals = struct {
    values: usize = 0,
    bytes: usize = 0,
    sum: i64 = 0,

    // Count a value and everything in it: the bytes of each string and name, and each number.
    fn add(totals: *Totals, value: Value) void {
        totals.values += 1;
        switch (value) {
            .number => |number| totals.sum += number,
            .string => |string| totals.bytes += string.len,
            .array => |items| for (items.items) |item| totals.add(item),
            .object => |members| for (members.items) |member| {
                totals.bytes += member.name.len;
                totals.add(member.value);
            },
            else => {},
        }
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const runs = try std.fmt.parseInt(usize, args.next() orelse "1", 10);

    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    const document = try stdin.interface.allocRemaining(gpa, .unlimited);
    defer gpa.free(document);

    var totals: Totals = .{};
    for (0..runs) |run| {
        const text = try std.fmt.allocPrint(gpa, "[{d},{s}]", .{ run, document });
        defer gpa.free(text);
        var value = try parse(gpa, text);
        defer value.deinit(gpa);
        totals.add(value);
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {} {}\n", .{ totals.values, totals.bytes, totals.sum });
    try stdout.interface.flush();
}
