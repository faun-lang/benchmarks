# Quicksort generated integers using Hoare partitioning.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $x = 0.U64
	var $values = List.with_capacity(n)
	for _ in 0..<n {
		$x = $x.times_wrap(6364136223846793005).plus_wrap(1442695040888963407)
		$values = $values.append($x)
	}
	sorted = sort($values, 0, n - 1)?
	for i in 1..<n {
		if sorted.get(i - 1)? > sorted.get(i)? {
			return Stdout.line!("not sorted")
		}
	}
	Stdout.line!("${sorted.first()?.to_str()} ${sorted.get(n // 2)?.to_str()} ${sorted.last()?.to_str()}")
}

sort : List(U64), U64, U64 -> Try(List(U64), [OutOfBounds])
sort = |values, lo, hi| {
	if lo >= hi {
		return Ok(values)
	}
	pivot = values.get((lo + hi) // 2)?
	var $a = values
	var $i = lo
	var $j = hi
	while True {
		while $a.get($i)? < pivot {
			$i = $i + 1
		}
		while $a.get($j)? > pivot {
			$j = $j - 1
		}
		if $i >= $j {
			break
		}
		$a = $a.swap($i, $j)?
		$i = $i + 1
		$j = $j - 1
	}
	sort(sort($a, lo, $j)?, $j + 1, hi)
}
