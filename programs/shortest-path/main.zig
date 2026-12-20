// Shortest path: count the steps across a maze of `#` walls and `.` floor.

const std = @import("std");
const Allocator = std.mem.Allocator;

// How many steps there are from `start` to `goal`. A place is its offset in
// the maze's text, and the one below it is `stride` further on.
fn walk(gpa: Allocator, maze: []u8, stride: usize, start: usize, goal: usize) !?u32 {
    var reached: std.ArrayList(usize) = .empty;
    defer reached.deinit(gpa);
    var next: std.ArrayList(usize) = .empty;
    defer next.deinit(gpa);
    try reached.append(gpa, start);
    maze[start] = '#';
    var steps: u32 = 0;
    while (reached.items.len > 0) : (steps += 1) {
        for (reached.items) |at| {
            if (at == goal) return steps;
            for ([_]usize{ at - 1, at + 1, at - stride, at + stride }) |to| {
                if (maze[to] == '.') {
                    maze[to] = '#';
                    try next.append(gpa, to);
                }
            }
        }
        std.mem.swap(std.ArrayList(usize), &reached, &next);
        next.clearRetainingCapacity();
    }
    return null;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    const maze = try stdin.interface.allocRemaining(gpa, .unlimited);
    defer gpa.free(maze);

    // The edges are wall, so the corners to walk between are one place in.
    const width = std.mem.indexOfScalar(u8, maze, '\n') orelse return error.NoLines;
    const stride = width + 1;
    const goal = maze.len - stride - 3;

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    if (try walk(gpa, maze, stride, stride + 1, goal)) |steps| {
        try stdout.interface.print("{d} steps\n", .{steps});
    } else {
        try stdout.interface.writeAll("no way through\n");
    }
    try stdout.interface.flush();
}
