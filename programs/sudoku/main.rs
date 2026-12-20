// Sudoku: solve puzzles by trying digits, and going back where none fits.

use std::io;

/// Whether `digit` is in no cell of the row, the column or the box of `at`.
fn fits(board: &[u8], at: usize, digit: u8) -> bool {
    let (row, column) = (at / 9 * 9, at % 9);
    let corner = at / 27 * 27 + column / 3 * 3;
    (0..9).all(|i| {
        board[row + i] != digit
            && board[column + i * 9] != digit
            && board[corner + i / 3 * 9 + i % 3] != digit
    })
}

fn solve(board: &mut [u8]) -> bool {
    let Some(at) = board.iter().position(|&cell| cell == b'0') else {
        return true;
    };
    for digit in b'1'..=b'9' {
        if fits(board, at, digit) {
            board[at] = digit;
            if solve(board) {
                return true;
            }
        }
    }
    board[at] = b'0';
    false
}

fn main() -> io::Result<()> {
    for puzzle in io::stdin().lines() {
        let mut board = puzzle?.into_bytes();
        if solve(&mut board) {
            println!("{}", String::from_utf8_lossy(&board));
        } else {
            println!("no solution");
        }
    }
    Ok(())
}
