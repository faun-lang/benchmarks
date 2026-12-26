# Move a tower of thirteen disks between linked stacks.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $moves = 0.U64
	var $sum = 0.U64
	for run in 0..<n {
		var $start = Empty
		for i in 0..<13.U64 {
			$start = Disk(run + 12 - i, $start)
		}
		(_, end, _, count) = move(13, $start, Empty, Empty, $moves)
		$moves = count
		$sum = $sum + sizes(end)
	}
	Stdout.line!("${$moves.to_str()} ${$sum.to_str()}")
}

Pile := [Empty, Disk(U64, Pile)]

sizes : Pile -> U64
sizes = |pile| match pile {
	Empty => 0
	Disk(size, rest) => size + sizes(rest)
}

move : U64, Pile, Pile, Pile, U64 -> (Pile, Pile, Pile, U64)
move = |n, source, dest, spare, moves| {
	if n == 0 {
		return (source, dest, spare, moves)
	}
	(a, c, b, steps) = move(n - 1, source, spare, dest, moves)
	match a {
		Empty => crash "Empty source"
		Disk(size, rest) => {
			match b {
				Empty => {}
				Disk(top, _) => if size > top {
					crash "Larger disk on a smaller one"
				}
			}
			(left, right, via, count) = move(n - 1, c, Disk(size, b), rest, steps + 1)
			(via, right, left, count)
		}
	}
}
