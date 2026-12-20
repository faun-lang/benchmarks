// Game of Life: run a pattern for some generations, and print the last.
import std;
import os;

// The cells are a row after another.
struct Grid { width: i64, height: i64 }

// Whether there is life at a place, which may be past an edge.
fn is_alive(grid: Grid, cells: bool[:], x: i64, y: i64) -> bool {
    cells[y % grid.height * grid.width + x % grid.width]
}

fn neighbours(grid: Grid, cells: bool[:], x: i64, y: i64) -> i64 {
    let left = x + grid.width - 1;
    let above = y + grid.height - 1;
    var count = 0;
    for dy in 3 {
        for dx in 3 {
            if (dx != 1 || dy != 1) && is_alive(grid, cells, left + dx, above + dy) { count++; }
        }
    }
    return count;
}

fn step(grid: Grid, cells: bool[:], next: bool[:]) {
    for y in grid.height {
        for x in grid.width {
            let count = neighbours(grid, cells, x, y);
            next[y * grid.width + x] = count == 3 || (count == 2 && is_alive(grid, cells, x, y));
        }
    }
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: game-of-life GENERATIONS < PATTERN"); }
    let generations, ok = parse_int(given[1]);
    guard ok else { abort("usage: game-of-life GENERATIONS < PATTERN"); }

    var grid = Grid { width: 0, height: 0 };
    var first: bool[>..] = [];
    var line: u8[>..] = [];
    while read_line(line) {
        grid.width = line.len;
        grid.height++;
        for cell in line { first.push(cell == '#'); }
        line.clear();
    }
    var second: bool[>..] = [];
    second.push_n(false, first.len);

    var cells: bool[:] = first;
    var next: bool[:] = second;
    for generation in generations {
        step(grid, cells, next);
        let last = cells;
        cells = next;
        next = last;
    }

    var out: u8[>..] = [];
    for y in grid.height {
        for x in grid.width { out.push(if is_alive(grid, cells, x, y) { '#' } else { '.' }); }
        out.push('\n');
    }
    write_stdout(out);
}
