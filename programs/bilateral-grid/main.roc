# Smooth an image in a grid of spatial and intensity coordinates.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 42.U64
	var $image = List.with_capacity(n * n)
	for y in 0..<n {
		for x in 0..<n {
			(s, r) = next($seed)
			$seed = s
			square = (x // 32 + y // 32) % 2 * 128
			v = ((x + y) * 96 // n + square + r.shr_wrap(59)).to_i64_wrap() - 16
			$image = $image.append(v.max(0).min(255).to_u8_wrap())
		}
	}
	width = n // 8 + 2
	var $sums = List.repeat(0.F64, width * width * 17)
	var $counts = List.repeat(0.F64, width * width * 17)
	for y in 0..<n {
		for x in 0..<n {
			k = $image.get(y * n + x)?.to_u64()
			i = ((y + 4) // 8 * width + (x + 4) // 8) * 17 + (k + 8) // 16
			$sums = $sums.update(i, |v| v + k.to_f64())?
			$counts = $counts.update(i, |v| v + 1)?
		}
	}
	sums = smooth($sums, width)
	counts = smooth($counts, width)
	var $total = 0.I64
	var $change = 0.I64
	for y in 0..<n {
		for x in 0..<n {
			k = $image.get(y * n + x)?.to_u64()
			v = sample(sums, width, x, y, k) / sample(counts, width, x, y, k)
			rounded = (v + 0.5).floor_to_i64_try()?
			$total = $total + rounded
			$change = $change + (rounded - k.to_i64_wrap()).abs()
		}
	}
	Stdout.line!("${$total.to_str()} ${$change.to_str()}")
}

smooth : List(F64), U64 -> List(F64)
smooth = |grid, width| blur(blur(blur(grid, 1, 17), 17, width), 17 * width, width)

blur : List(F64), U64, U64 -> List(F64)
blur = |grid, stride, extent| {
	var $out = List.with_capacity(grid.len())
	for i in 0..<grid.len() {
		at = i // stride % extent
		var $sum = 0.F64
		for (k, w) in [1.F64, 4, 6, 4, 1].iter().with_index() {
			if at + k >= 2 and at + k < extent + 2 {
				$sum = $sum + w * grid.get(i + k * stride - 2 * stride).ok_or(0)
			}
		}
		$out = $out.append($sum)
	}
	$out
}

lerp : F64, F64, F64 -> F64
lerp = |a, b, t| a + (b - a) * t

sample : List(F64), U64, U64, U64, U64 -> F64
sample = |grid, width, x, y, k| {
	start = (y // 8 * width + x // 8) * 17 + k // 16
	tx = (x % 8).to_f64() / 8
	ty = (y % 8).to_f64() / 8
	tz = (k % 16).to_f64() / 16
	row = |i| lerp(grid.get(i).ok_or(0), grid.get(i + 17).ok_or(0), tx)
	plane = |i| lerp(row(i), row(i + 17 * width), ty)
	lerp(plane(start), plane(start + 1), tz)
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
