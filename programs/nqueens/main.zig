// Nqueens: count the ways to place n queens on an n by n board, none attacking
// another, by extending every partial placement a row at a time.
// Zig after Koka's test/bench/cpp/nqueens.cpp (Apache-2.0), by way of this repo's
// C. Placements share their tails, and, as upstream frees nothing, the lists come
// from an arena freed when the program ends.

const std = @import("std");
const Allocator = std.mem.Allocator;

// A list that shares its tail; the empty list is null.
fn List(comptime T: type) type {
    return struct {
        head: T,
        tail: ?*const @This(),

        fn cons(arena: Allocator, head: T, tail: ?*const @This()) !*const @This() {
            const xs = try arena.create(@This());
            xs.* = .{ .head = head, .tail = tail };
            return xs;
        }
    };
}

const Placement = ?*const List(u32);
const Placements = ?*const List(Placement);

fn len(xs: Placements) usize {
    var n: usize = 0;
    var cur = xs;
    while (cur) |node| : (cur = node.tail) n += 1;
    return n;
}

fn safe(queen: u32, xs: Placement) bool {
    var cur = xs;
    var diag: u32 = 1;
    while (cur) |node| : (cur = node.tail) {
        const q = node.head;
        if (queen == q or queen == q + diag or queen + diag == q) return false;
        diag += 1;
    }
    return true;
}

fn appendSafe(arena: Allocator, k: u32, soln: Placement, solns: Placements) !Placements {
    var acc = solns;
    var n = k;
    while (n > 0) : (n -= 1) {
        if (safe(n, soln)) acc = try List(Placement).cons(arena, try List(u32).cons(arena, n, soln), acc);
    }
    return acc;
}

fn extend(arena: Allocator, n: u32, solns: Placements) !Placements {
    var acc: Placements = null;
    var cur = solns;
    while (cur) |node| : (cur = node.tail) acc = try appendSafe(arena, n, node.head, acc);
    return acc;
}

fn findSolutions(arena: Allocator, n: u32) !Placements {
    var acc: Placements = try List(Placement).cons(arena, null, null);
    for (0..n) |_| acc = try extend(arena, n, acc);
    return acc;
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u32, args.next() orelse return error.Usage, 10);
    const solutions = try findSolutions(init.arena.allocator(), n);

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n", .{len(solutions)});
    try stdout.interface.flush();
}
