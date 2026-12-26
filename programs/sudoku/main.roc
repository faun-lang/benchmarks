# Solve each puzzle by backtracking at the first empty square.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	for! line in Stdin.lines() {
		match solve(line?.to_utf8()) {
			Ok(board) => Stdout.write_bytes!(board.append(10))?
			Err(_) => Stdout.line!("no solution")?
		}
	}
	Ok({})
}

solve : List(U8) -> Try(List(U8), [Impossible, OutOfBounds])
solve = |board| {
	at = match board.find_first_index(|b| b == '0') {
		Err(_) => {
			return Ok(board)
		}
		Ok(index) => index
	}
	for digit in "123456789".iter_utf8() {
		if fits(board, at, digit) {
			match solve(board.set(at, digit)?) {
				Ok(answer) => {
					return Ok(answer)
				}
				Err(_) => {}
			}
		}
	}
	Err(Impossible)
}

fits : List(U8), U64, U8 -> Bool
fits = |board, at, digit| {
	row = at // 9 * 9
	col = at % 9
	corner = at // 27 * 27 + col // 3 * 3
	for i in 0..<9.U64 {
		if board.get(row + i) == Ok(digit) or board.get(col + i * 9) == Ok(digit) or board.get(corner + i // 3 * 9 + i % 3) == Ok(digit) {
			return False
		}
	}
	True
}
