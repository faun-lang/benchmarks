# Build a suffix array by doubling and compute common prefixes with Kasai’s algorithm.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	text = generate(n)?
	var $ranks = text.map(U8.to_u32)
	positions = List.from_iter((0..<n).iter().map(U64.to_u32_wrap))
	var $sa = counting_sort(positions, $ranks, 256)?
	var $k = 1.U64
	var $classes = 256.U64
	while $k < n {
		var $order = List.with_capacity(n)
		for i in (n - $k)..<n {
			$order = $order.append(i.to_u32_wrap())
		}
		for pos in $sa {
			if pos.to_u64() >= $k {
				$order = $order.append(pos - $k.to_u32_wrap())
			}
		}
		$sa = counting_sort($order, $ranks, $classes)?
		var $new = List.repeat(0.U32, n)
		var $rank = 0.U32
		var $previous = (0.U32, 0.U32)
		for pos in $sa {
			i = pos.to_u64()
			pair = ($ranks.get(i)?, $ranks.get(i + $k).ok_or(0))
			if pair != $previous {
				$rank = $rank + 1
			}
			$new = $new.set(i, $rank)?
			$previous = pair
		}
		$ranks = $new
		$classes = $rank.to_u64()
		if $classes == n {
			break
		}
		$k = 2 * $k
	}
	var $h = 0.U64
	var $sum = 0.U64
	var $longest = 0.U64
	for i in 0..<n {
		rank = $ranks.get(i)?.to_u64()
		if rank == 1 or n == 1 {
			$h = 0
		} else {
			j = $sa.get(rank - 2)?.to_u64()
			while i + $h < n and j + $h < n and text.get(i + $h)? == text.get(j + $h)? {
				$h = $h + 1
			}
			$sum = $sum + $h
			$longest = $longest.max($h)
			if $h > 0 {
				$h = $h - 1
			}
		}
	}
	checksum = $sa.fold(0xcbf29ce484222325.U64, |hash, i| hash.bitwise_xor(i.to_u64()).times_wrap(0x100000001b3))
	Stdout.line!("${$sum.to_str()} ${$longest.to_str()}\n${checksum.to_str()}")
}

counting_sort : List(U32), List(U32), U64 -> Try(List(U32), [OutOfBounds])
counting_sort = |order, ranks, classes| {
	var $counts = List.repeat(0.U32, classes + 1)
	for pos in order {
		rank = ranks.get(pos.to_u64())?.to_u64()
		$counts = $counts.update(rank, |x| x + 1)?
	}
	var $start = 0.U32
	for r in 0..<$counts.len() {
		count = $counts.get(r)?
		$counts = $counts.set(r, $start)?
		$start = $start + count
	}
	var $out = List.repeat(0.U32, order.len())
	for pos in order {
		r = ranks.get(pos.to_u64())?.to_u64()
		i = $counts.get(r)?
		$out = $out.set(i.to_u64(), pos)?
		$counts = $counts.set(r, i + 1)?
	}
	Ok($out)
}

generate : U64 -> Try(List(U8), [OutOfBounds])
generate = |n| {
	var $seed = 0.U64
	var $text = List.with_capacity(n)
	while $text.len() < n {
		(s, r) = next($seed)
		$seed = s
		if $text.len() < 64 or r % 4 == 0 {
			$text = $text.append('a' + (r // 4 % 4).to_u8_wrap())
		} else {
			start = r.shr_wrap(32) % $text.len()
			for j in 0..<(8 + r // 16 % 56).min(n - $text.len()) {
				b = $text.get(start + j)?
				$text = $text.append(b)
			}
		}
	}
	Ok($text)
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
