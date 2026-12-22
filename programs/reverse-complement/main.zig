// Reverse-complement: write each DNA record as its strand's other half, back to front.
const std = @import("std");

fn complements() [256]u8 {
    var table: [256]u8 = undefined;
    for (&table, 0..) |*other, code| other.* = @intCast(code);
    for ("ACGTUMRWSYKVHDBN", "TGCAAKYWSRMBDHVN") |code, other| {
        table[code] = other;
        table[std.ascii.toLower(code)] = other;
    }
    return table;
}

fn writeReversed(out: *std.Io.Writer, bases: []u8, table: *const [256]u8) !void {
    std.mem.reverse(u8, bases);
    for (bases) |*base| base.* = table[base.*];
    var lines = std.mem.window(u8, bases, 60, 60);
    while (lines.next()) |line| {
        if (line.len > 0) try out.print("{s}\n", .{line});
    }
}

pub fn main(init: std.process.Init) !void {
    const table = complements();
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    var out_buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &out_buffer);
    const out = &stdout.interface;

    var bases: std.ArrayList(u8) = .empty;
    defer bases.deinit(init.gpa);
    while (try stdin.interface.takeDelimiter('\n')) |line| {
        if (std.mem.startsWith(u8, line, ">")) {
            try writeReversed(out, bases.items, &table);
            bases.clearRetainingCapacity();
            try out.print("{s}\n", .{line});
        } else {
            try bases.appendSlice(init.gpa, line);
        }
    }
    try writeReversed(out, bases.items, &table);
    try out.flush();
}
