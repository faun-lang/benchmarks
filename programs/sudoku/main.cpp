// Sudoku: solve puzzles by trying digits, and going back where none fits.
#include <iostream>
#include <print>
#include <string>

// Whether `digit` is in no cell of the row, the column or the box of `at`.
bool fits(const std::string& board, std::size_t at, char digit) {
    std::size_t row = at / 9 * 9, column = at % 9, corner = at / 27 * 27 + column / 3 * 3;
    for (std::size_t i = 0; i < 9; i++)
        if (board[row + i] == digit || board[column + i * 9] == digit
            || board[corner + i / 3 * 9 + i % 3] == digit)
            return false;
    return true;
}

bool solve(std::string& board) {
    auto at = board.find('0');
    if (at == std::string::npos) return true;
    for (char digit = '1'; digit <= '9'; digit++) {
        if (fits(board, at, digit)) {
            board[at] = digit;
            if (solve(board)) return true;
        }
    }
    board[at] = '0';
    return false;
}

int main() {
    std::ios::sync_with_stdio(false);
    for (std::string board; std::cin >> board;) std::println("{}", solve(board) ? board : "no solution");
}
