// Sudoku: solve 20 hard puzzles by exact cover, choosing the most constrained constraint first and backtracking.
// Zig after plb2's src/c/sudoku.c (MIT; plb2 is CC0), Attractive Chaos's
// improvement of Guenter Stertenbrink's suexco.c. plb2 has no Zig sudoku.
//
// Copyright (c) 2011-2023 by Attractive Chaos <attractor@live.co.uk>
//
// Permission is hereby granted, free of charge, to any person obtaining
// a copy of this software and associated documentation files (the
// "Software"), to deal in the Software without restriction, including
// without limitation the rights to use, copy, modify, merge, publish,
// distribute, sublicense, and/or sell copies of the Software, and to
// permit persons to whom the Software is furnished to do so, subject to
// the following conditions:
//
// The above copyright notice and this permission notice shall be
// included in all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
// MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
// NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS
// BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN
// ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN
// CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

const std = @import("std");

// The 729 choices of a digit for a cell, against 324 constraints: a row and
// column, a box and digit, a row and digit, and a column and digit. Each
// constraint has 9 choices, and each choice meets 4 constraints.
const Aux = struct {
    r: [324][9]u16, // M(r[c][i], c) is a non-zero element
    c: [729][4]u16, // M(r, c[r][j]) is a non-zero element

    fn init() Aux {
        var a: Aux = undefined;
        var nr = [_]u8{0} ** 324;
        var r: usize = 0;
        for (0..9) |i| {
            for (0..9) |j| {
                for (0..9) |k| {
                    a.c[r] = .{
                        @intCast(9 * i + j), // row-column constraint
                        @intCast((i / 3 * 3 + j / 3) * 9 + k + 81), // box-number constraint
                        @intCast(9 * i + k + 162), // row-number constraint
                        @intCast(9 * j + k + 243), // col-number constraint
                    };
                    r += 1;
                }
            }
        }
        for (0..729) |row| {
            for (a.c[row]) |k| {
                a.r[k][nr[k]] = @intCast(row);
                nr[k] += 1;
            }
        }
        return a;
    }
};

const Candidate = struct { min: u8, c: u16 };

// Update the state vectors when we pick up choice r; set the choice. Returns
// the constraint with the fewest choices left among those changed.
fn updateFor(aux: *const Aux, sr: *[729]i8, sc: *[324]u8, r: usize) Candidate {
    var min: Candidate = .{ .min = 10, .c = 0 };
    for (aux.c[r]) |c| sc[c] |= 1 << 7;
    for (aux.c[r]) |c| { // update # available choices
        for (aux.r[c]) |rr| {
            sr[rr] += 1;
            if (sr[rr] != 1) continue; // update the row status
            for (aux.c[rr]) |cc| {
                sc[cc] -%= 1;
                if (sc[cc] < min.min) min = .{ .min = sc[cc], .c = cc }; // register the minimum number
            }
        }
    }
    return min;
}

// Update but revert the choice.
fn updateRev(aux: *const Aux, sr: *[729]i8, sc: *[324]u8, r: usize) void {
    for (aux.c[r]) |c| sc[c] &= 0x7f;
    for (aux.c[r]) |c| { // update # available choices
        for (aux.r[c]) |rr| {
            sr[rr] -= 1;
            if (sr[rr] != 0) continue; // update the row status
            for (aux.c[rr]) |cc| sc[cc] +%= 1; // update the count array
        }
    }
}

// Solve a Sudoku given in the standard dot and number form, writing every
// solution, and return how many there are.
fn solve(aux: *const Aux, s: *const [81]u8, w: *std.Io.Writer) !usize {
    var sr = [_]i8{0} ** 729; // sr[r]: # times the row is forbidden by others
    var sc = [_]u8{9} ** 324; // bit 1-7: # allowed choices; bit 8: the constraint has been used or not
    var cr = [_]i8{-1} ** 81; // cr[i]: row chosen at step i
    var cc = [_]i16{-1} ** 81; // cc[i]: col chosen at step i
    var out: [81]u8 = s.*;
    var hints: isize = 0;
    var n: usize = 0;
    for (s, 0..) |cell, i| {
        if (cell >= '1' and cell <= '9') {
            _ = updateFor(aux, &sr, &sc, i * 9 + (cell - '1')); // set the choice
            hints += 1; // count the number of hints
        }
    }
    var forward = true; // false: backtrack
    var cand: Candidate = .{ .min = 10, .c = 0 };
    var i: isize = 0;
    while (true) {
        while (i >= 0 and i < 81 - hints) { // maximum 81-hints steps
            var at: usize = @intCast(i);
            if (forward) {
                var min = cand.min;
                cc[at] = @intCast(cand.c);
                if (min > 1) {
                    for (sc, 0..) |count, c| {
                        if (count < min) {
                            min = count;
                            cc[at] = @intCast(c); // choose the top constraint
                            if (min <= 1) break; // this is for acceleration; slower without this line
                        }
                    }
                }
                if (min == 0 or min == 10) { // backtrack
                    cr[at] = -1;
                    forward = false;
                    i -= 1;
                    if (i < 0) break;
                    at = @intCast(i);
                }
            }
            const c: usize = @intCast(cc[at]);
            if (!forward and cr[at] >= 0) {
                updateRev(aux, &sr, &sc, aux.r[c][@intCast(cr[at])]); // revert the choice
            }
            var r2: usize = @intCast(cr[at] + 1);
            while (r2 < 9) : (r2 += 1) { // search for the choice to make
                if (sr[aux.r[c][r2]] == 0) break; // found if the state equals 0
            }
            if (r2 < 9) {
                cand = updateFor(aux, &sr, &sc, aux.r[c][r2]); // set the choice
                cr[at] = @intCast(r2);
                i += 1;
                forward = true; // moving forward
            } else {
                cr[at] = -1;
                forward = false;
                i -= 1; // backtrack
            }
        }
        if (i < 0) break;
        for (0..@intCast(i)) |j| {
            const r = aux.r[@intCast(cc[j])][@intCast(cr[j])];
            out[r / 9] = @intCast(r % 9 + '1');
        }
        try w.print("{s}\n", .{&out});
        n += 1;
        i -= 1;
        forward = false; // backtrack
    }
    return n;
}

const hard20 = [_]*const [81]u8{
    "..............3.85..1.2.......5.7.....4...1...9.......5......73..2.1........4...9",
    ".......12........3..23..4....18....5.6..7.8.......9.....85.....9...4.5..47...6...",
    ".2..5.7..4..1....68....3...2....8..3.4..2.5.....6...1...2.9.....9......57.4...9..",
    "........3..1..56...9..4..7......9.5.7.......8.5.4.2....8..2..9...35..1..6........",
    "12.3....435....1....4........54..2..6...7.........8.9...31..5.......9.7.....6...8",
    "1.......2.9.4...5...6...7...5.9.3.......7.......85..4.7.....6...3...9.8...2.....1",
    ".......39.....1..5..3.5.8....8.9...6.7...2...1..4.......9.8..5..2....6..4..7.....",
    "12.3.....4.....3....3.5......42..5......8...9.6...5.7...15..2......9..6......7..8",
    "..3..6.8....1..2......7...4..9..8.6..3..4...1.7.2.....3....5.....5...6..98.....5.",
    "1.......9..67...2..8....4......75.3...5..2....6.3......9....8..6...4...1..25...6.",
    "..9...4...7.3...2.8...6...71..8....6....1..7.....56...3....5..1.4.....9...2...7..",
    "....9..5..1.....3...23..7....45...7.8.....2.......64...9..1.....8..6......54....7",
    "4...3.......6..8..........1....5..9..8....6...7.2........1.27..5.3....4.9........",
    "7.8...3.....2.1...5.........4.....263...8.......1...9..9.6....4....7.5...........",
    "3.7.4...........918........4.....7.....16.......25..........38..9....5...2.6.....",
    "........8..3...4...9..2..6.....79.......612...6.5.2.7...8...5...1.....2.4.5.....3",
    ".......1.4.........2...........5.4.7..8...3....1.9....3..4..2...5.1........8.6...",
    ".......12....35......6...7.7.....3.....4..8..1...........12.....8.....4..5....6..",
    "1.......2.9.4...5...6...7...5.3.4.......6........58.4...2...6...3...9.8.7.......1",
    ".....1.2.3...4.5.....6....7..2.....1.8..9..3.4.....8..5....2....9..3.4....67.....",
};

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "200", 10);
    const aux = try init.gpa.create(Aux);
    defer init.gpa.destroy(aux);
    aux.* = .init();

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    for (0..n) |_| {
        for (hard20) |puzzle| {
            _ = try solve(aux, puzzle, out);
            try out.writeByte('\n');
        }
    }
    try out.flush();
}
