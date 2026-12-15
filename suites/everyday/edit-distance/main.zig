// Edit distance: how many letters to change to turn one word into another.

const std = @import("std");
const Allocator = std.mem.Allocator;

fn distance(gpa: Allocator, from: []const u8, to: []const u8) !usize {
    // How far the letters of `from` so far are from each beginning of `to`.
    const row = try gpa.alloc(usize, to.len + 1);
    defer gpa.free(row);
    for (row, 0..) |*cell, i| cell.* = i;
    for (from) |letter| {
        var corner = row[0];
        row[0] += 1;
        for (to, 0..) |other, i| {
            const change = corner + @intFromBool(letter != other);
            corner = row[i + 1];
            row[i + 1] = @min(change, row[i] + 1, corner + 1);
        }
    }
    return row[to.len];
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    while (try stdin.interface.takeDelimiter('\n')) |line| {
        if (std.mem.indexOfScalar(u8, line, ' ')) |space| {
            const from = line[0..space];
            const to = line[space + 1 ..];
            try out.print("{s} {s} {d}\n", .{ from, to, try distance(gpa, from, to) });
        } else {
            try out.writeAll("not two words\n");
        }
    }
    try out.flush();
}
