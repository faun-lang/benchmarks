# Extend each placement by one safe queen at a time.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $row = [Empty]
	for _ in 0..<n {
		var $next = []
		for placement in $row {
			for column in 0..<n {
				if safe(placement, column, 1) {
					$next = $next.append(Queen(column, placement))
				}
			}
		}
		$row = $next
	}
	Stdout.line!($row.len().to_str())
}

Placement := [Empty, Queen(U64, Placement)]

safe : Placement, U64, U64 -> Bool
safe = |placement, column, distance|
	match placement {
		Empty => True
		Queen(x, rest) =>
			x != column and x + distance != column and column + distance != x and safe(rest, column, distance + 1)
	}
