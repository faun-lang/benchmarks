# Find reachable pairs by extending only the paths new to each round.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 0.U64
	var $edges = Dict.empty()
	var $paths = Set.empty()
	var $delta = []
	for i in 0..<n {
		start = i // 64 * 64
		size = (n - start).min(64)
		x = i.to_u32_wrap()
		(s, r) = next($seed)
		$seed = s
		for _ in 0..<(1 + r % 3) {
			(t, a) = next($seed)
			$seed = t
			y = (start + a % size).to_u32_wrap()
			$edges = $edges.update(x, |old| Ok(old.ok_or([]).append(y)))
			if !$paths.contains((x, y)) {
				$paths = $paths.insert((x, y))
				$delta = $delta.append((x, y))
			}
		}
	}
	var $rounds = 0.U64
	while !$delta.is_empty() {
		var $new = []
		for (x, y) in $delta {
			for z in $edges.get(y)? {
				if !$paths.contains((x, z)) {
					$paths = $paths.insert((x, z))
					$new = $new.append((x, z))
				}
			}
		}
		$delta = $new
		$rounds = $rounds + 1
	}
	sum = $paths.fold(0.U64, |acc, (x, z)| acc.plus_wrap(x.to_u64() * z.to_u64()))
	Stdout.line!("${$paths.len().to_str()} ${$rounds.to_str()} ${sum.to_str()}")
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
