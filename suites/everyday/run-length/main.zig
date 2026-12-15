// Run-length encoding: write each run of a letter as the letter and a count.

const std = @import("std");

fn encode(out: *std.Io.Writer, line: []const u8) !void {
    var start: usize = 0;
    while (start < line.len) {
        var end = start + 1;
        while (end < line.len and line[end] == line[start]) end += 1;
        try out.print("{c}{d}", .{ line[start], end - start });
        start = end;
    }
    try out.writeByte('\n');
}

pub fn main(init: std.process.Init) !void {
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    while (try stdin.interface.takeDelimiter('\n')) |line| try encode(&stdout.interface, line);
    try stdout.interface.flush();
}
