# Build adjacency lists and search from four random vertices.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 0.U64
	var $graph = List.repeat([], n)
	for _ in 0..<(4 * n) {
		(s, x) = next($seed)
		(t, y) = next(s)
		$seed = t
		a = x % n
		b = y % n
		$graph = $graph.update(a, |row| row.append(b))?
		$graph = $graph.update(b, |row| row.append(a))?
	}
	for _ in 0..<4 {
		(s, x) = next($seed)
		$seed = s
		source = x % n
		var $distance = List.repeat(-1.I64, n).set(source, 0)?
		var $queue = [source]
		var $head = 0.U64
		var $sum = 0.I64
		while $head < $queue.len() {
			v = $queue.get($head)?
			$head = $head + 1
			d = $distance.get(v)? + 1
			for w in $graph.get(v)? {
				if $distance.get(w)? < 0 {
					$distance = $distance.set(w, d)?
					$queue = $queue.append(w)
					$sum = $sum + d
				}
			}
		}
		Stdout.line!("${$queue.len().to_str()} ${$sum.to_str()}")?
	}
	Ok({})
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
