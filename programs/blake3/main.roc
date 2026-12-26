# Hash a million bytes with the BLAKE3 binary tree of chunks.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 0.U64
	var $bytes = List.with_capacity(1000000)
	for _ in 0..<125000 {
		(s, r) = next($seed)
		$seed = s
		for j in 0..<8.U8 {
			$bytes = $bytes.append(r.shr_wrap(8 * j).to_u8_wrap())
		}
	}
	for _ in 0..<n {
		digest = tree($bytes, 0, root)?.join_map(|w| [w.to_u8_wrap(), w.shr_wrap(8).to_u8_wrap(), w.shr_wrap(16).to_u8_wrap(), w.shr_wrap(24).to_u8_wrap()])
		for (i, b) in digest.iter().with_index() {
			$bytes = $bytes.set(i, b)?
		}
	}
	Stdout.line!(hex($bytes.take_first(32)))
}

tree : List(U8), U64, U32 -> Try(List(U32), [OutOfBounds])
tree = |bytes, counter, flags| {
	if bytes.len() > 1024 {
		var $left = 1024.U64
		while 2 * $left < bytes.len() {
			$left = 2 * $left
		}
		a = tree(bytes.take_first($left), counter, 0)?
		b = tree(bytes.drop_first($left), counter + $left // 1024, 0)?
		return compress(initial, a.concat(b), 0, 64, parent.bitwise_or(flags))
	}
	blocks = ((bytes.len() + 63) // 64).max(1)
	var $cv = initial
	for i in 0..<blocks {
		block = bytes.sublist({ start: i * 64, len: 64 })
		padded = block.concat(List.repeat(0, 64 - block.len()))
		var $words = []
		for j in 0..<16.U64 {
			$words = $words.append(U32.from_le_bytes(padded, 4 * j)?)
		}
		start = if i == 0 {
			chunk_start
		} else {
			0
		}
		end = if i + 1 == blocks {
			chunk_end.bitwise_or(flags)
		} else {
			0
		}
		$cv = compress($cv, $words, counter, block.len().to_u32_wrap(), start.bitwise_or(end))?
	}
	Ok($cv)
}

compress : List(U32), List(U32), U64, U32, U32 -> Try(List(U32), [OutOfBounds])
compress = |cv, block, counter, length, flags| {
	var $v = cv.concat(initial.take_first(4)).concat([counter.to_u32_wrap(), counter.shr_wrap(32).to_u32_wrap(), length, flags])
	var $m = block
	for _ in 0..<7 {
		for (i, (a, b, c, d)) in lanes.iter().with_index() {
			$v = mix($v, a, b, c, d, $m.get(2 * i)?, $m.get(2 * i + 1)?)?
		}
		words = $m
		$m = permutation.map(|i| words.get(i).ok_or(0))
	}
	Ok($v.take_first(8).map2($v.drop_first(8), U32.bitwise_xor))
}

lanes : List((U64, U64, U64, U64))
lanes = [(0, 4, 8, 12), (1, 5, 9, 13), (2, 6, 10, 14), (3, 7, 11, 15), (0, 5, 10, 15), (1, 6, 11, 12), (2, 7, 8, 13), (3, 4, 9, 14)]

mix : List(U32), U64, U64, U64, U64, U32, U32 -> Try(List(U32), [OutOfBounds])
mix = |v, a, b, c, d, x, y| {
	a1 = v.get(a)?.plus_wrap(v.get(b)?).plus_wrap(x)
	d1 = rotate(v.get(d)?.bitwise_xor(a1), 16)
	c1 = v.get(c)?.plus_wrap(d1)
	b1 = rotate(v.get(b)?.bitwise_xor(c1), 12)
	a2 = a1.plus_wrap(b1).plus_wrap(y)
	d2 = rotate(d1.bitwise_xor(a2), 8)
	c2 = c1.plus_wrap(d2)
	b2 = rotate(b1.bitwise_xor(c2), 7)
	v.set(a, a2)?.set(b, b2)?.set(c, c2)?.set(d, d2)
}

chunk_start : U32
chunk_start = 1

chunk_end : U32
chunk_end = 2

parent : U32
parent = 4

root : U32
root = 8

initial : List(U32)
initial = [
	0x6a09e667,
	0xbb67ae85,
	0x3c6ef372,
	0xa54ff53a,
	0x510e527f,
	0x9b05688c,
	0x1f83d9ab,
	0x5be0cd19,
]

permutation : List(U64)
permutation = [2, 6, 3, 10, 7, 0, 4, 13, 1, 11, 12, 5, 9, 14, 15, 8]

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}

rotate : U32, U8 -> U32
rotate = |x, k| x.shr_wrap(k).bitwise_or(x.shl_wrap(32 - k))

hex : List(U8) -> Str
hex = |bytes| {
	digits = "0123456789abcdef".to_utf8()
	text = bytes.join_map(|b| [digits.get((b // 16).to_u64()).ok_or(0), digits.get((b % 16).to_u64()).ok_or(0)])
	Str.from_utf8(text).ok_or("")
}
