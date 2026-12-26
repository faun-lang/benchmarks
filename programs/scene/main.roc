# Compose local transforms down a tree of moving objects.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	(seed, root) = build(n, 42)
	var $state = seed
	var $scene = root
	var $sum = 0.I64
	for _ in 0..<100 {
		for _ in 0..<100 {
			(s, r) = next($state)
			(t, moved) = move($scene, r % (n + 1), s)?
			$state = t
			$scene = moved
		}
		(placed, total) = place($scene, identity)
		$scene = placed
		$sum = $sum + total
	}
	Stdout.line!("${size($scene).to_str()} ${$sum.to_str()}")
}

Transform : { c : F64, s : F64, x : F64, y : F64 }

Tree := [Node(Transform, Transform, List(Tree))]

identity : Transform
identity = { c: 1, s: 0, x: 0, y: 0 }

transform : U64 -> Transform
transform = |r| {
	field = |k| (r.shr_wrap(k) % 64).to_f64()
	a = field(0) - 31.5
	b = field(8) - 31.5
	length = (a * a + b * b).sqrt()
	{ c: a / length, s: b / length, x: field(16) - 32, y: field(24) - 32 }
}

build : U64, U64 -> (U64, Tree)
build = |depth, seed| {
	(s, r) = next(seed)
	var $state = s
	var $children = []
	if depth > 0 {
		for _ in 0..<(1 + r.shr_wrap(32) % 4) {
			(t, child) = build(depth - 1, $state)
			$state = t
			$children = $children.append(child)
		}
	}
	($state, Node(transform(r), identity, $children))
}

size : Tree -> U64
size = |Node(_, _, children)| 1 + children.map(size).sum()

move : Tree, U64, U64 -> Try((U64, Tree), [OutOfBounds])
move = |Node(local, world, children), steps, seed| {
	(s, r) = next(seed)
	if steps == 0 or children.is_empty() {
		return Ok((s, Node(transform(r), world, children)))
	}
	i = r % children.len()
	(t, child) = move(children.get(i)?, steps - 1, s)?
	Ok((t, Node(local, world, children.set(i, child)?)))
}

place : Tree, Transform -> (Tree, I64)
place = |Node(l, _, children), p| {
	world = {
		c: p.c * l.c - p.s * l.s,
		s: p.s * l.c + p.c * l.s,
		x: p.c * l.x - p.s * l.y + p.x,
		y: p.s * l.x + p.c * l.y + p.y,
	}
	v = world.x + world.y
	var $sum = if v < 0 {
		v.ceiling_to_i64_try().ok_or(0)
	} else {
		v.floor_to_i64_try().ok_or(0)
	}
	var $placed = []
	for child in children {
		(tree, part) = place(child, world)
		$placed = $placed.append(tree)
		$sum = $sum + part
	}
	(Node(l, world, $placed), $sum)
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
