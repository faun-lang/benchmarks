// Nqueens: count the ways to place n queens on an n by n board, a row at a time.
import std;
import os;

// A placement: the column of the queen in each row so far, the latest first.
struct Queen { column: i64, before: Queen&<u32>? }

fn safe(column: i64, placement: Queen?) -> bool {
    var queen = placement;
    var rows = 1;
    while queen {
        if column == queen.column || column == queen.column + rows || column == queen.column - rows { return false; }
        queen .= queen.before;
        rows++;
    }
    return true;
}

fn main() {
    let size, ok = parse_int(args()[1]);
    guard ok else { abort("usage: nqueens SIZE"); }
    var queens: Queen[>..] = [];
    // Each row's placements follow the row before's, the first the empty one.
    var placements: (Queen?)[>..] = [null];
    var start = 0;
    for row in size {
        let end = placements.len;
        for i in start..end {
            let placement = placements[i];
            for column in size {
                if safe(column, placement) {
                    placements.push(queens.push(Queen { column: column, before: placement }));
                }
            }
        }
        start = end;
    }
    print(placements.len - start);
}
