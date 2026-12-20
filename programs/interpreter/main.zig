// Interpreter: parse a small Lisp into trees, and walk them to run it.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Operator = enum { add, subtract, multiply, remainder, less };

const Expr = union(enum) {
    number: u64,
    argument: usize,
    @"if": *const [3]Expr,
    binary: struct { operator: Operator, operands: *const [2]Expr },
    call: struct { function: usize, arguments: []const Expr },
};

const ParseError = error{ UnexpectedEnd, UnexpectedToken, UnknownName, WrongOperands, OutOfMemory };

// The tree lives in an arena, freed all at once when the program is done.
const Parser = struct {
    arena: Allocator,
    tokens: []const []const u8,
    at: usize = 0,
    functions: std.ArrayList([]const u8) = .empty,

    fn tokenize(arena: Allocator, source: []const u8) ![]const []const u8 {
        var tokens: std.ArrayList([]const u8) = .empty;
        var start: ?usize = null;
        for (source, 0..) |c, i| {
            if (c == '(' or c == ')' or std.ascii.isWhitespace(c)) {
                if (start) |s| try tokens.append(arena, source[s..i]);
                start = null;
                if (!std.ascii.isWhitespace(c)) try tokens.append(arena, source[i .. i + 1]);
            } else if (start == null) {
                start = i;
            }
        }
        if (start) |s| try tokens.append(arena, source[s..]);
        return tokens.items;
    }

    fn peek(parser: *Parser) ?[]const u8 {
        return if (parser.at < parser.tokens.len) parser.tokens[parser.at] else null;
    }

    fn next(parser: *Parser) ![]const u8 {
        const token = parser.peek() orelse return error.UnexpectedEnd;
        parser.at += 1;
        return token;
    }

    fn expect(parser: *Parser, wanted: []const u8) !void {
        if (!std.mem.eql(u8, try parser.next(), wanted)) return error.UnexpectedToken;
    }

    // The bodies of every function defined, in order.
    fn program(parser: *Parser) ParseError![]const Expr {
        var bodies: std.ArrayList(Expr) = .empty;
        while (parser.peek() != null) try bodies.append(parser.arena, try parser.definition());
        return bodies.items;
    }

    fn definition(parser: *Parser) ParseError!Expr {
        try parser.expect("(");
        try parser.expect("def");
        try parser.functions.append(parser.arena, try parser.next());
        try parser.expect("(");
        var parameters: std.ArrayList([]const u8) = .empty;
        while (true) {
            const token = try parser.next();
            if (std.mem.eql(u8, token, ")")) break;
            try parameters.append(parser.arena, token);
        }
        const body = try parser.expr(parameters.items);
        try parser.expect(")");
        return body;
    }

    fn expr(parser: *Parser, parameters: []const []const u8) ParseError!Expr {
        const token = try parser.next();
        if (!std.mem.eql(u8, token, "(")) {
            if (std.fmt.parseInt(u64, token, 10)) |number| {
                return .{ .number = number };
            } else |_| {
                return .{ .argument = try find(parameters, token) };
            }
        }
        const head = try parser.next();
        var parts: std.ArrayList(Expr) = .empty;
        while (parser.peek()) |next_token| {
            if (std.mem.eql(u8, next_token, ")")) break;
            try parts.append(parser.arena, try parser.expr(parameters));
        }
        try parser.expect(")");
        if (std.mem.eql(u8, head, "if")) return .{ .@"if" = try operands(3, parts.items) };
        const operators = std.StaticStringMap(Operator).initComptime(.{
            .{ "+", .add },
            .{ "-", .subtract },
            .{ "*", .multiply },
            .{ "%", .remainder },
            .{ "<", .less },
        });
        const operator = operators.get(head) orelse
            return .{ .call = .{ .function = try find(parser.functions.items, head), .arguments = parts.items } };
        return .{ .binary = .{ .operator = operator, .operands = try operands(2, parts.items) } };
    }
};

fn find(names: []const []const u8, name: []const u8) !usize {
    for (names, 0..) |known, i| {
        if (std.mem.eql(u8, known, name)) return i;
    }
    return error.UnknownName;
}

fn operands(comptime n: usize, parts: []const Expr) !*const [n]Expr {
    if (parts.len != n) return error.WrongOperands;
    return parts[0..n];
}

// Each call's arguments go in a new list, freed when the call returns.
fn evaluate(gpa: Allocator, expr: Expr, arguments: []const u64, bodies: []const Expr) Allocator.Error!u64 {
    switch (expr) {
        .number => |number| return number,
        .argument => |index| return arguments[index],
        .@"if" => |parts| {
            const condition = try evaluate(gpa, parts[0], arguments, bodies);
            return evaluate(gpa, if (condition != 0) parts[1] else parts[2], arguments, bodies);
        },
        .binary => |binary| {
            const a = try evaluate(gpa, binary.operands[0], arguments, bodies);
            const b = try evaluate(gpa, binary.operands[1], arguments, bodies);
            return switch (binary.operator) {
                .add => a +% b,
                .subtract => a -% b,
                .multiply => a *% b,
                .remainder => a % b,
                .less => @intFromBool(a < b),
            };
        },
        .call => |call| {
            const values = try gpa.alloc(u64, call.arguments.len);
            defer gpa.free(values);
            for (call.arguments, values) |part, *value| value.* = try evaluate(gpa, part, arguments, bodies);
            return evaluate(gpa, bodies[call.function], values, bodies);
        },
    }
}

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u64, args.next() orelse return error.Usage, 10);

    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    const source = try stdin.interface.allocRemaining(arena, .unlimited);
    var parser: Parser = .{ .arena = arena, .tokens = try Parser.tokenize(arena, source) };
    const bodies = try parser.program();
    if (bodies.len == 0) return error.NoFunctions;

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n", .{try evaluate(init.gpa, bodies[bodies.len - 1], &.{n}, bodies)});
    try stdout.interface.flush();
}
