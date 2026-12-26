# Compute Levenshtein distances a row at a time.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	for! line in Stdin.lines() {
		match line?.split_on(" ") {
			[a, b] => {
				d = distance(a.to_utf8(), b.to_utf8())?
				Stdout.line!("${a} ${b} ${d.to_str()}")?
			}
			_ => Stdout.line!("not two words")?
		}
	}
	Ok({})
}

distance : List(U8), List(U8) -> Try(U64, [OutOfBounds])
distance = |a, b| {
	var $row = List.from_iter((0..=b.len()).iter())
	for (i, x) in a.iter().with_index() {
		var $next = [i + 1]
		for (j, y) in b.iter().with_index() {
			change = $row.get(j)? + (
				if x == y {
					0
				} else {
					1
				}
			)
			insert = $next.get(j)? + 1
			delete = $row.get(j + 1)? + 1
			$next = $next.append(change.min(insert).min(delete))
		}
		$row = $next
	}
	$row.get(b.len())
}
