// Sudoku: solve puzzles by trying digits, and going back where none fits.

const std = @import("std");

// Whether `digit` is in no cell of the row, the column or the box of `at`.
fn fits(board: []const u8, at: usize, digit: u8) bool {
    const row = at / 9 * 9;
    const column = at % 9;
    const corner = at / 27 * 27 + column / 3 * 3;
    for (0..9) |i| {
        if (board[row + i] == digit or
            board[column + i * 9] == digit or
            board[corner + i / 3 * 9 + i % 3] == digit) return false;
    }
    return true;
}

fn solve(board: []u8) bool {
    const at = std.mem.indexOfScalar(u8, board, '0') orelse return true;
    for ("123456789") |digit| {
        if (fits(board, at, digit)) {
            board[at] = digit;
            if (solve(board)) return true;
        }
    }
    board[at] = '0';
    return false;
}

pub fn main(init: std.process.Init) !void {
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    while (try stdin.interface.takeDelimiter('\n')) |board| {
        // The line is solved where it lies, in the reader's buffer.
        if (solve(board)) {
            try out.print("{s}\n", .{board});
        } else {
            try out.writeAll("no solution\n");
        }
    }
    try out.flush();
}
