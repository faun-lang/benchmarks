# Index intervals in an implicit tree and measure coverage of each query.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	(state, intervals) = generate(11, n)
	(_, queries) = generate(state, n)
	(tree, level) = build(intervals)?
	root = (1.U64).shl_wrap(level) - 1
	var $overlaps = 0.U64
	var $covered = 0.U64
	for query in queries {
		hits = search(tree, root, level, query, [])?
		$overlaps = $overlaps + hits.len()
		var $end = 0.U64
		for hit in hits {
			start = hit.start.max(query.start)
			stop = hit.end.min(query.end)
			if stop > $end {
				$covered = $covered + (stop - start.max($end))
				$end = stop
			}
		}
	}
	Stdout.line!("${$overlaps.to_str()} ${$covered.to_str()}")
}

Interval : { start : U64, end : U64, largest : U64 }

generate : U64, U64 -> (U64, List(Interval))
generate = |seed, n| {
	var $state = seed
	var $items = List.with_capacity(n)
	for _ in 0..<n {
		(s, a) = next($state)
		(t, b) = next(s)
		$state = t
		start = a.shr_wrap(36)
		end = start + b.shr_wrap(50)
		$items = $items.append({ start, end, largest: end })
	}
	($state, $items)
}

build = |intervals| {
	var $tree = intervals.sort_by(|item| item.start)
	n = $tree.len()
	# Track the right edge for children that fall beyond the list.
	var $edge = (n - 1) // 2 * 2
	var $largest = $tree.get($edge)?.end
	var $level = 0.U8
	var $half = 1.U64
	while 2 * $half <= n {
		var $i = 2 * $half - 1
		while $i < n {
			node = $tree.get($i)?
			left = $tree.get($i - $half)?.largest
			right = if $i + $half < n {
				$tree.get($i + $half)?.largest
			} else {
				$largest
			}
			$tree = $tree.set($i, { ..node, largest: node.end.max(left).max(right) })?
			$i = $i + 4 * $half
		}
		$level = $level + 1
		$edge = if $edge.shr_wrap($level) % 2 == 1 {
			$edge - $half
		} else {
			$edge + $half
		}
		if $edge < n {
			$largest = $largest.max($tree.get($edge)?.largest)
		}
		$half = $half * 2
	}
	Ok(($tree, $level))
}

search : List(Interval), U64, U8, Interval, List(Interval) -> Try(List(Interval), [OutOfBounds])
search = |tree, x, level, query, hits| {
	var $out = hits
	if level <= 3 {
		first = x.shr_wrap(level).shl_wrap(level)
		past = first + (2.U64).shl_wrap(level) - 1
		for i in first..<past.min(tree.len()) {
			item = tree.get(i)?
			if item.start >= query.end {
				break
			}
			if item.end > query.start {
				$out = $out.append(item)
			}
		}
	} else {
		half = (1.U64).shl_wrap(level - 1)
		if x - half >= tree.len() or tree.get(x - half)?.largest > query.start {
			$out = search(tree, x - half, level - 1, query, $out)?
		}
		if x < tree.len() {
			node = tree.get(x)?
			if node.start < query.end {
				if node.end > query.start {
					$out = $out.append(node)
				}
				$out = search(tree, x + half, level - 1, query, $out)?
			}
		}
	}
	Ok($out)
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
