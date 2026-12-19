// Sudoku: solve puzzles by trying digits, and going back where none fits.
#include <stdbool.h>
#include <stdio.h>
#include <string.h>

// Whether `digit` is in no cell of the row, the column or the box of `at`.
static bool fits(const char *board, int at, char digit) {
    int row = at / 9 * 9, column = at % 9, corner = at / 27 * 27 + column / 3 * 3;
    for (int i = 0; i < 9; i++)
        if (board[row + i] == digit || board[column + i * 9] == digit
            || board[corner + i / 3 * 9 + i % 3] == digit)
            return false;
    return true;
}

static bool solve(char *board) {
    char *empty = strchr(board, '0');
    if (!empty) return true;
    for (char digit = '1'; digit <= '9'; digit++) {
        if (fits(board, empty - board, digit)) {
            *empty = digit;
            if (solve(board)) return true;
        }
    }
    *empty = '0';
    return false;
}

int main(void) {
    char board[82];
    while (scanf("%81s", board) == 1) puts(solve(board) ? board : "no solution");
    return 0;
}
