// Nqueens: count the ways to place n queens on an n by n board, a row at a time.
const std = @import("std");

// A placement: the column of the queen in each row so far, the latest first.
const Queen = struct {
    column: usize,
    before: ?*const Queen,
};

fn safe(column: usize, placement: ?*const Queen) bool {
    var queen = placement;
    var rows: usize = 1;
    while (queen) |q| : ({
        queen = q.before;
        rows += 1;
    }) {
        if (column == q.column or column == q.column + rows or column + rows == q.column) return false;
    }
    return true;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const size = try std.fmt.parseInt(usize, args.next() orelse "8", 10);

    // Placements share their queens, so no queen is freed before the program ends.
    var placements: std.ArrayList(?*const Queen) = .empty;
    try placements.append(gpa, null);
    for (0..size) |_| {
        var extended: std.ArrayList(?*const Queen) = .empty;
        for (placements.items) |placement| {
            for (0..size) |column| {
                if (!safe(column, placement)) continue;
                const queen = try gpa.create(Queen);
                queen.* = .{ .column = column, .before = placement };
                try extended.append(gpa, queen);
            }
        }
        placements.deinit(gpa);
        placements = extended;
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\n", .{placements.items.len});
    try stdout.interface.flush();
}
