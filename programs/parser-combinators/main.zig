// Parser combinators: work out lines of arithmetic with a parser built from combinators.
const std = @import("std");
const Allocator = std.mem.Allocator;
const Error = Allocator.Error;

const Binding = struct { name: []const u8, value: i64 };

const Mark = struct { rest: []const u8, bound: usize };

const Input = struct {
    rest: []const u8,
    bindings: std.ArrayList(Binding),
    gpa: Allocator,

    fn mark(input: *const Input) Mark {
        return .{ .rest = input.rest, .bound = input.bindings.items.len };
    }

    fn reset(input: *Input, start: Mark) void {
        input.rest = start.rest;
        input.bindings.shrinkRetainingCapacity(start.bound);
    }

    fn skipSpaces(input: *Input) void {
        input.rest = std.mem.trimStart(u8, input.rest, " ");
    }
};

// A parser takes what it matches from the start of the input and returns its
// value, or null if it fails. Combinators take parsers when the program is
// compiled, so each call of one is a direct call.
fn Parser(comptime T: type) type {
    return struct {
        pub const Value = T;
        run: *const fn (*Input) Error!?T,
    };
}

fn Pair(comptime A: type, comptime B: type) type {
    return struct { first: A, second: B };
}

fn token(comptime word: []const u8) Parser([]const u8) {
    return .{ .run = struct {
        fn run(input: *Input) Error!?[]const u8 {
            input.skipSpaces();
            if (!std.mem.startsWith(u8, input.rest, word)) return null;
            input.rest = input.rest[word.len..];
            return word;
        }
    }.run };
}

fn span(comptime matches: fn (u8) bool) Parser([]const u8) {
    return .{ .run = struct {
        fn run(input: *Input) Error!?[]const u8 {
            input.skipSpaces();
            var length: usize = 0;
            while (length < input.rest.len and matches(input.rest[length])) length += 1;
            if (length == 0) return null;
            defer input.rest = input.rest[length..];
            return input.rest[0..length];
        }
    }.run };
}

const number: Parser(i64) = .{ .run = struct {
    fn run(input: *Input) Error!?i64 {
        const digits = try span(std.ascii.isDigit).run(input) orelse return null;
        return std.fmt.parseInt(i64, digits, 10) catch null;
    }
}.run };

const name = span(std.ascii.isLower);

// One parser then another, keeping the first's result, the second's, or both.
fn left(comptime first: anytype, comptime second: anytype) @TypeOf(first) {
    return .{ .run = struct {
        fn run(input: *Input) Error!?@TypeOf(first).Value {
            const value = try first.run(input) orelse return null;
            _ = try second.run(input) orelse return null;
            return value;
        }
    }.run };
}

fn right(comptime first: anytype, comptime second: anytype) @TypeOf(second) {
    return .{ .run = struct {
        fn run(input: *Input) Error!?@TypeOf(second).Value {
            _ = try first.run(input) orelse return null;
            return second.run(input);
        }
    }.run };
}

fn pair(comptime first: anytype, comptime second: anytype) Parser(Pair(@TypeOf(first).Value, @TypeOf(second).Value)) {
    const Both = Pair(@TypeOf(first).Value, @TypeOf(second).Value);
    return .{ .run = struct {
        fn run(input: *Input) Error!?Both {
            const a = try first.run(input) orelse return null;
            const b = try second.run(input) orelse return null;
            return .{ .first = a, .second = b };
        }
    }.run };
}

fn choice(comptime first: anytype, comptime second: @TypeOf(first)) @TypeOf(first) {
    return .{ .run = struct {
        fn run(input: *Input) Error!?@TypeOf(first).Value {
            const start = input.mark();
            if (try first.run(input)) |value| return value;
            input.reset(start);
            return second.run(input);
        }
    }.run };
}

// Returns how many times the parser matched, as keeping their results would
// need memory that nothing here reads.
fn many(comptime repeated: anytype) Parser(usize) {
    return .{ .run = struct {
        fn run(input: *Input) Error!?usize {
            var count: usize = 0;
            var start = input.mark();
            while (try repeated.run(input)) |_| : (count += 1) start = input.mark();
            input.reset(start);
            return count;
        }
    }.run };
}

fn map(comptime mapped: anytype, comptime function: anytype) Parser(@typeInfo(@TypeOf(function)).@"fn".return_type.?) {
    const T = @typeInfo(@TypeOf(function)).@"fn".return_type.?;
    return .{ .run = struct {
        fn run(input: *Input) Error!?T {
            return function(try mapped.run(input) orelse return null);
        }
    }.run };
}

const Operation = *const fn (i64, i64) i64;

// One or more operands with an operator between each two, worked out from
// the left, as Parsec's `chainl1`.
fn chain(comptime operand: Parser(i64), comptime operator: Parser(Operation)) Parser(i64) {
    const next = pair(operator, operand);
    return .{ .run = struct {
        fn run(input: *Input) Error!?i64 {
            var value = try operand.run(input) orelse return null;
            while (true) {
                const start = input.mark();
                const step = try next.run(input) orelse {
                    input.reset(start);
                    return value;
                };
                value = step.first(value, step.second);
            }
        }
    }.run };
}

// The value bound to the name `named` parses.
fn lookup(comptime named: Parser([]const u8)) Parser(i64) {
    return .{ .run = struct {
        fn run(input: *Input) Error!?i64 {
            const found = try named.run(input) orelse return null;
            var i = input.bindings.items.len;
            while (i > 0) {
                i -= 1;
                const binding = input.bindings.items[i];
                if (std.mem.eql(u8, binding.name, found)) return binding.value;
            }
            return null;
        }
    }.run };
}

// Binds the name `binding` parses to its value, for the rest of the line.
fn bind(comptime binding: Parser(Pair([]const u8, i64))) Parser(i64) {
    return .{ .run = struct {
        fn run(input: *Input) Error!?i64 {
            const found = try binding.run(input) orelse return null;
            try input.bindings.append(input.gpa, .{ .name = found.first, .value = found.second });
            return found.second;
        }
    }.run };
}

fn operation(comptime symbol: []const u8, comptime function: fn (i64, i64) i64) Parser(Operation) {
    return map(token(symbol), struct {
        fn yield(_: []const u8) Operation {
            return function;
        }
    }.yield);
}

fn add(a: i64, b: i64) i64 {
    return a +% b;
}

fn subtract(a: i64, b: i64) i64 {
    return a -% b;
}

fn multiply(a: i64, b: i64) i64 {
    return a *% b;
}

const end: Parser(void) = .{ .run = struct {
    fn run(input: *Input) Error!?void {
        input.skipSpaces();
        if (input.rest.len != 0) return null;
    }
}.run };

// `expression` is defined from `factor`, so `factor` reaches it through a
// function that names it.
const parenthesized: Parser(i64) = .{ .run = struct {
    fn run(input: *Input) Error!?i64 {
        return expression.run(input);
    }
}.run };

const factor = choice(number, choice(lookup(name), right(token("("), left(parenthesized, token(")")))));
const term = chain(factor, operation("*", multiply));
const expression = chain(term, choice(operation("+", add), operation("-", subtract)));
const definition = bind(left(pair(right(token("let"), name), right(token("="), expression)), token(";")));
const line = right(many(definition), left(expression, end));

pub fn main(init: std.process.Init) !void {
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    var input: Input = .{ .rest = "", .bindings = .empty, .gpa = init.gpa };
    defer input.bindings.deinit(init.gpa);
    var lines: usize = 0;
    var wrong: usize = 0;
    var total: i64 = 0;
    while (try stdin.interface.takeDelimiter('\n')) |text| {
        input.rest = text;
        input.bindings.clearRetainingCapacity();
        lines += 1;
        if (try line.run(&input)) |value| total +%= value else wrong += 1;
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("lines {d}\nwrong {d}\ntotal {d}\n", .{ lines, wrong, total });
    try stdout.interface.flush();
}
