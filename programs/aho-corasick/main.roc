# Count pattern occurrences by following trie transitions and failure links.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 0.U64
	var $trie = [empty]
	var $ends = []
	for _ in 0..<2000 {
		(s, r) = next($seed)
		$seed = s
		var $node = 0.U64
		for _ in 0..<(4 + r % 8) {
			(t, x) = next($seed)
			$seed = t
			letter = x % 8
			parent = $trie.get($node)?
			child = parent.links.get(letter)?
			if child == 0 {
				fresh = $trie.len()
				links = parent.links.set(letter, fresh.to_u32_wrap())?
				$trie = $trie.set($node, { ..parent, links })?.append(empty)
				$node = fresh
			} else {
				$node = child.to_u64()
			}
		}
		$trie = $trie.update($node, |node| { ..node, outputs: node.outputs + 1 })?
		$ends = $ends.append($node)
	}
	var $text = List.with_capacity(n)
	while $text.len() < n {
		(s, r) = next($seed)
		$seed = s
		for k in 0..<8.U8 {
			if $text.len() == n {
				break
			}
			$text = $text.append((r.shr_wrap(8 * k) % 8).to_u8_wrap())
		}
	}

	var $queue = $trie.get(0)?.links.keep_if(|i| i != 0).map(U32.to_u64)
	var $head = 0.U64
	while $head < $queue.len() {
		i = $queue.get($head)?
		$head = $head + 1
		node = $trie.get(i)?
		failure = $trie.get(node.fail)?
		var $links = node.links
		for (letter, child) in node.links.iter().with_index() {
			fallback = failure.links.get(letter)?
			if child == 0 {
				$links = $links.set(letter, fallback)?
			} else {
				$trie = $trie.update(child.to_u64(), |c| { ..c, fail: fallback.to_u64() })?
				$queue = $queue.append(child.to_u64())
			}
		}
		$trie = $trie.set(i, { ..node, links: $links, outputs: node.outputs + failure.outputs })?
	}

	var $visits = List.repeat(0.U64, $trie.len())
	var $at = 0.U64
	var $total = 0.U64
	for b in $text {
		$at = $trie.get($at)?.links.get(b.to_u64())?.to_u64()
		$total = $total + $trie.get($at)?.outputs
		$visits = $visits.update($at, |v| v + 1)?
	}
	for i in $queue.iter_rev() {
		v = $visits.get(i)?
		$visits = $visits.update($trie.get(i)?.fail, |old| old + v)?
	}
	var $sum = 0.U64
	for i in $ends {
		$sum = $sum.times_wrap(31).plus_wrap($visits.get(i)?)
	}
	Stdout.line!("${$total.to_str()}\n${$sum.to_str()}")
}

empty : { links : List(U32), outputs : U64, fail : U64 }
empty = { links: List.repeat(0, 8), outputs: 0, fail: 0 }

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
