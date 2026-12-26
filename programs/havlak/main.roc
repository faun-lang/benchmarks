# Find loop headers in control-flow graphs by Havlak’s algorithm.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 0.U64
	var $loops = 0.U64
	var $depths = 0.U64
	for _ in 0..<n {
		var $graph = { seed: $seed, at: 2.U64, links: [(0.U64, 2.U64)] }
		for _ in 0..<50 {
			$graph = nest($graph, 1)
		}
		$seed = $graph.seed
		count = $graph.at + 1
		var $succ = List.repeat([], count)
		var $pred = List.repeat([], count)
		for (a, b) in $graph.links.append(($graph.at, 1)) {
			$succ = $succ.update(a, |edges| edges.append(b))?
			$pred = $pred.update(b, |edges| edges.append(a))?
		}
		(loops, depths) = analyze($succ, $pred)?
		$loops = $loops + loops
		$depths = $depths + depths
	}
	Stdout.line!("${$loops.to_str()} ${$depths.to_str()}")
}

Graph : { seed : U64, at : U64, links : List((U64, U64)) }

base : List((U64, U64))
base = [(0, 1), (1, 2), (1, 3), (2, 4), (3, 4), (4, 5), (5, 6), (5, 7), (6, 8), (7, 8), (8, 9), (8, 5), (4, 1), (9, 0), (9, 10)]

nest : Graph, U64 -> Graph
nest = |{ seed, at, links }, depth| {
	(s, r) = next(seed)
	var $state = s
	var $block = at + 1
	var $edges = links.append((at, at + 1))
	for _ in 0..<(1 + r % 6) {
		(t, x) = next($state)
		if x % 4 == 0 and depth < 5 {
			nested = nest({ seed: t, at: $block, links: $edges }, depth + 1)
			$state = nested.seed
			$block = nested.at
			$edges = nested.links
		} else {
			$state = t
			for (a, b) in base {
				$edges = $edges.append(($block + a, $block + b))
			}
			$block = $block + 10
		}
	}
	{ seed: $state, at: $block + 1, links: $edges.append(($block, $block + 1)).append(($block, at)) }
}

# A leave marker records the last descendant when the search returns.
preorder = |succ| {
	count = List.len(succ)
	var $number = List.repeat(count, count)
	var $last = List.repeat(0.U64, count)
	var $order = []
	var $stack = [Enter(0.U64)]
	while !$stack.is_empty() {
		event = $stack.last()?
		$stack = $stack.drop_last(1)
		match event {
			Leave(i) => {
				$last = $last.set(i, $order.len() - 1)?
			}
			Enter(block) => if $number.get(block)? == count {
				i = $order.len()
				$number = $number.set(block, i)?
				$order = $order.append(block)
				$stack = $stack.append(Leave(i))
				for child in succ.get(block)?.iter_rev() {
					$stack = $stack.append(Enter(child))
				}
			}
		}
	}
	Ok({ order: $order, number: $number, last: $last })
}

find : List(U64), U64 -> Try((List(U64), U64), [OutOfBounds])
find = |parents, i| {
	p = parents.get(i)?
	if p == i {
		return Ok((parents, i))
	}
	(updated, root) = find(parents, p)?
	Ok((updated.set(i, root)?, root))
}

analyze = |succ, pred| {
	{ order, number, last } = preorder(succ)?
	n = order.len()
	var $back = List.repeat([], n)
	var $other = List.repeat([], n)
	for (w, block) in order.iter().with_index() {
		for p in List.get(pred, block)? {
			v = number.get(p)?
			if w <= v and v <= last.get(w)? {
				$back = $back.update(w, |xs| xs.append(v))?
			} else {
				$other = $other.update(w, |xs| xs.append(v))?
			}
		}
	}
	var $parent = List.from_iter((0..<n).iter())
	var $header = $parent
	var $pooled = List.repeat(False, n)
	var $is_header = List.repeat(False, n)
	for w in (0..<n).iter_rev() {
		var $pool = []
		for v in $back.get(w)? {
			if v == w {
				$is_header = $is_header.set(w, True)?
			} else {
				(parents, x) = find($parent, v)?
				$parent = parents
				if !$pooled.get(x)? {
					$pooled = $pooled.set(x, True)?
					$pool = $pool.append(x)
				}
			}
		}
		var $i = 0.U64
		while $i < $pool.len() {
			x = $pool.get($i)?
			$i = $i + 1
			for v in $other.get(x)? {
				(parents, y) = find($parent, v)?
				$parent = parents
				if w < y and y <= last.get(w)? and !$pooled.get(y)? {
					$pooled = $pooled.set(y, True)?
					$pool = $pool.append(y)
				}
			}
		}
		if !$pool.is_empty() {
			$is_header = $is_header.set(w, True)?
		}
		for x in $pool {
			$parent = $parent.set(x, w)?
			$header = $header.set(x, w)?
		}
	}
	var $depth = []
	var $total = 0.U64
	var $loops = 0.U64
	for (i, h) in $header.iter().with_index() {
		d = if h == i {
			1
		} else {
			$depth.get(h)? + 1
		}
		$depth = $depth.append(d)
		if $is_header.get(i)? {
			$loops = $loops + 1
			$total = $total + d
		}
	}
	Ok(($loops, $total))
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
