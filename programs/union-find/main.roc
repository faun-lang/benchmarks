# Build a minimum spanning forest with Kruskal’s algorithm.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 0.U64
	var $edges = List.with_capacity(4 * n)
	for _ in 0..<(4 * n) {
		(s1, a) = next($seed)
		(s2, b) = next(s1)
		(s3, c) = next(s2)
		$seed = s3
		$edges = $edges.append({ a: (a % n).to_u32_wrap(), b: (b % n).to_u32_wrap(), weight: c % 1000000 })
	}

	var $parents = List.with_capacity(n)
	for i in 0..<n {
		$parents = $parents.append(i.to_u32_wrap())
	}
	var $sizes = List.repeat(1.U32, n)
	var $total = 0.U64
	var $joined = 0.U64
	for edge in $edges.sort_by(|e| e.weight) {
		(p, a) = find($parents, edge.a)?
		(q, b) = find(p, edge.b)?
		$parents = q
		if a != b {
			sa = $sizes.get(a.to_u64())?
			sb = $sizes.get(b.to_u64())?
			(root, child) = if sa >= sb {
				(a, b)
			} else {
				(b, a)
			}
			$parents = $parents.set(child.to_u64(), root)?
			$sizes = $sizes.set(root.to_u64(), sa + sb)?
			$total = $total + edge.weight
			$joined = $joined + 1
		}
	}
	Stdout.line!("${$total.to_str()} ${$joined.to_str()} ${(n - $joined).to_str()}")
}

find : List(U32), U32 -> Try((List(U32), U32), [OutOfBounds])
find = |parents, vertex| {
	parent = parents.get(vertex.to_u64())?
	if parent == vertex {
		Ok((parents, vertex))
	} else {
		grandparent = parents.get(parent.to_u64())?
		find(parents.set(vertex.to_u64(), grandparent)?, grandparent)
	}
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
