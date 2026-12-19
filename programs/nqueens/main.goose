// Nqueens: count the ways to place n queens on an n by n board, none attacking
// another, by extending every partial placement a row at a time.
// After Koka's test/bench/koka/nqueens.kk (Apache-2.0), taking the board's size
// as an argument. A placement is a linked list that shares its tail.
import std;
import os;

// A queen's column, and the placement of the rows before it.
struct Cell { queen: i64, tail: Cell&<u32>? }

fn safe(queen: i64, placement: Cell?) -> bool {
    var diag = 1;
    var at = placement;
    while at {
        if queen == at.queen || queen == at.queen + diag || queen == at.queen - diag { return false; }
        diag++;
        at .= at.tail;
    }
    return true;
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: nqueens N"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: nqueens N"); }

    var cells: Cell[>..] = [];
    // Every row's placements, one row after another; the first is the empty one.
    var placements: (Cell?)[>..] = [null];
    var start = 0;
    for row in n {
        let end = placements.len;
        for i in start..end {
            let placement = placements[i];
            var queen = n;
            while queen > 0 {
                if safe(queen, placement) {
                    placements.push(cells.push(Cell { queen: queen, tail: placement }));
                }
                queen--;
            }
        }
        start = end;
    }
    print(placements.len - start);
}
