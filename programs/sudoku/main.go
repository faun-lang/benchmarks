// Sudoku: solve puzzles by trying digits, and going back where none fits.
package main

import (
	"bufio"
	"bytes"
	"fmt"
	"log"
	"os"
)

// fits says whether digit is in no cell of the row, the column or the box of at.
func fits(board []byte, at int, digit byte) bool {
	row, column := at/9*9, at%9
	corner := at/27*27 + column/3*3
	for i := range 9 {
		if board[row+i] == digit || board[column+i*9] == digit || board[corner+i/3*9+i%3] == digit {
			return false
		}
	}
	return true
}

func solve(board []byte) bool {
	at := bytes.IndexByte(board, '0')
	if at < 0 {
		return true
	}
	for digit := byte('1'); digit <= '9'; digit++ {
		if fits(board, at, digit) {
			board[at] = digit
			if solve(board) {
				return true
			}
		}
	}
	board[at] = '0'
	return false
}

func main() {
	puzzles := bufio.NewScanner(os.Stdin)
	for puzzles.Scan() {
		board := puzzles.Bytes()
		if solve(board) {
			fmt.Println(string(board))
		} else {
			fmt.Println("no solution")
		}
	}
	if err := puzzles.Err(); err != nil {
		log.Fatal(err)
	}
}
