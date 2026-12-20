// Sudoku: solve puzzles by trying digits, and going back where none fits.
import std;
import os;

// Whether `digit` is in no cell of the row, the column or the box of `at`.
fn fits(board: u8[:], at: i64, digit: u8) -> bool {
    let row = at / 9 * 9;
    let column = at % 9;
    let corner = at / 27 * 27 + column / 3 * 3;
    for i in 9 {
        if board[row + i] == digit || board[column + i * 9] == digit ||
           board[corner + i / 3 * 9 + i % 3] == digit { return false; }
    }
    return true;
}

recursive fn solve(board: u8[:]) -> bool {
    let at = position(board, '0');
    if at < 0 { return true; }
    for digit: u8 in '1'..'9' + 1 {
        if fits(board, at, digit) {
            board[at] = digit;
            if solve(board) { return true; }
        }
    }
    board[at] = '0';
    return false;
}

fn main() {
    var board: u8[>..] = [];
    var out: u8[>..] = [];
    while read_line(board) {
        if solve(board) { format(out, board, "\n"); } else { out.append("no solution\n"); }
        board.clear();
        if out.len >= 65536 { write_stdout(out); out.clear(); }
    }
    write_stdout(out);
}
