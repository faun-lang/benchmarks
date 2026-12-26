# Find shortest paths with a binary min-heap.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 0.U64
	var $edges = List.with_capacity(6 * n)
	for i in 0..<n {
		for k in 0..<6 {
			to = if k == 0 {
				(i + 1) % n
			} else {
				$seed = step($seed)
				$seed.shr_wrap(32) % n
			}
			$seed = step($seed)
			weight = $seed.shr_wrap(32) % 1000 + 1
			$edges = $edges.append({ to: to.to_u32_wrap(), weight: weight.to_u32_wrap() })
		}
	}
	var $best = List.repeat(0xffffffffffffffff.U64, n).set(0, 0)?
	var $heap = [{ distance: 0.U64, node: 0.U32 }]
	while !$heap.is_empty() {
		nearest = $heap.get(0)?
		$heap = pop($heap)?
		u = nearest.node.to_u64()
		if nearest.distance <= $best.get(u)? {
			for k in 0..<6.U64 {
				edge = $edges.get(6 * u + k)?
				v = edge.to.to_u64()
				distance = nearest.distance + edge.weight.to_u64()
				if distance < $best.get(v)? {
					$best = $best.set(v, distance)?
					$heap = push($heap, { distance, node: edge.to })?
				}
			}
		}
	}
	Stdout.line!("${$best.sum().to_str()} ${$best.max()?.to_str()}")
}

step : U64 -> U64
step = |x| x.times_wrap(6364136223846793005).plus_wrap(1442695040888963407)

Entry : { distance : U64, node : U32 }

push : List(Entry), Entry -> Try(List(Entry), [OutOfBounds])
push = |heap, entry| {
	var $i = heap.len()
	var $h = heap.append(entry)
	while $i > 0 {
		parent = ($i - 1) // 2
		if $h.get(parent)?.distance <= entry.distance {
			break
		}
		$h = $h.swap(parent, $i)?
		$i = parent
	}
	Ok($h)
}

pop : List(Entry) -> Try(List(Entry), [OutOfBounds])
pop = |heap| {
	var $h = heap.drop_swap(0)
	var $i = 0.U64
	while 2 * $i + 1 < $h.len() {
		left = 2 * $i + 1
		right = left + 1
		child = if right < $h.len() and $h.get(right)?.distance < $h.get(left)?.distance {
			right
		} else {
			left
		}
		if $h.get($i)?.distance <= $h.get(child)?.distance {
			break
		}
		$h = $h.swap($i, child)?
		$i = child
	}
	Ok($h)
}
