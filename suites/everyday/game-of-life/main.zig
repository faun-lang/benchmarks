// Game of Life: run a pattern for some generations, and print the last.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Grid = struct {
    width: usize,
    height: usize,
    cells: []bool,

    fn parse(gpa: Allocator, text: []const u8) !Grid {
        var cells: std.ArrayList(bool) = .empty;
        var width: usize = 0;
        var height: usize = 0;
        var lines = std.mem.splitScalar(u8, std.mem.trimEnd(u8, text, "\n"), '\n');
        while (lines.next()) |line| : (height += 1) {
            width = line.len;
            for (line) |cell| try cells.append(gpa, cell == '#');
        }
        return .{ .width = width, .height = height, .cells = try cells.toOwnedSlice(gpa) };
    }

    // Whether there is life at a place, which may be past an edge.
    fn isAlive(grid: Grid, x: usize, y: usize) bool {
        return grid.cells[y % grid.height * grid.width + x % grid.width];
    }

    fn neighbours(grid: Grid, x: usize, y: usize) usize {
        const left = x + grid.width - 1;
        const above = y + grid.height - 1;
        var count: usize = 0;
        for (0..3) |dy| {
            for (0..3) |dx| {
                if ((dx != 1 or dy != 1) and grid.isAlive(left + dx, above + dy)) count += 1;
            }
        }
        return count;
    }

    // Write the generation after this one into `next`.
    fn step(grid: Grid, next: Grid) void {
        for (0..grid.height) |y| {
            for (0..grid.width) |x| {
                const at = y * grid.width + x;
                next.cells[at] = switch (grid.neighbours(x, y)) {
                    2 => grid.cells[at],
                    3 => true,
                    else => false,
                };
            }
        }
    }

    fn show(grid: Grid, out: *std.Io.Writer) !void {
        for (0..grid.height) |y| {
            for (grid.cells[y * grid.width ..][0..grid.width]) |cell| {
                try out.writeByte(if (cell) '#' else '.');
            }
            try out.writeByte('\n');
        }
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const generations = try std.fmt.parseInt(u32, args.next() orelse return error.Usage, 10);

    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    const text = try stdin.interface.allocRemaining(gpa, .unlimited);
    defer gpa.free(text);

    var grid = try Grid.parse(gpa, text);
    defer gpa.free(grid.cells);
    var next = grid;
    next.cells = try gpa.alloc(bool, grid.cells.len);
    defer gpa.free(next.cells);
    for (0..generations) |_| {
        grid.step(next);
        std.mem.swap(Grid, &grid, &next);
    }

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try grid.show(&stdout.interface);
    try stdout.interface.flush();
}
