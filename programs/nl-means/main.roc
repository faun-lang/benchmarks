# Denoise a grayscale image by comparing seven-by-seven patches.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 42.U64
	var $pixels = List.with_capacity(n * n)
	for y in 0..<n {
		for x in 0..<n {
			(s, r) = next($seed)
			$seed = s
			$pixels = $pixels.append(0.75 * ((x + y).to_f64() / (2 * n).to_f64()) + 0.25 * (r.shr_wrap(11).to_f64() / 9007199254740992))
		}
	}
	image = $pixels
	pixel = |x, y| image.get(clamp(y, n) * n + clamp(x, n)).ok_or(0)
	p = n + 6
	var $sums = List.repeat(0.F64, n * n)
	var $weights = List.repeat(0.F64, n * n)
	for dy in -3.I64..=3 {
		for dx in -3.I64..=3 {
			var $differences = List.with_capacity(p * p)
			for j in 0..<p {
				for i in 0..<p {
					x = i.to_i64_wrap() - 3
					y = j.to_i64_wrap() - 3
					d = pixel(x, y) - pixel(x + dx, y + dy)
					$differences = $differences.append(d * d)
				}
			}
			var $columns = List.with_capacity(n * p)
			for y in 0..<n {
				for x in 0..<p {
					var $sum = 0.F64
					for t in 0..<7.U64 {
						$sum = $sum + $differences.get((y + t) * p + x)?
					}
					$columns = $columns.append($sum)
				}
			}
			for y in 0..<n {
				for x in 0..<n {
					var $distance = 0.F64
					for t in 0..<7.U64 {
						$distance = $distance + $columns.get(y * p + x + t)?
					}
					w = weight($distance)
					value = pixel(x.to_i64_wrap() + dx, y.to_i64_wrap() + dy)
					$sums = $sums.update(y * n + x, |v| v + w * value)?
					$weights = $weights.update(y * n + x, |v| v + w)?
				}
			}
		}
	}
	total = $sums.map2($weights, |s, w| (s / w * 255 + 0.5).floor_to_u64_try().ok_or(0)).sum()
	Stdout.line!(total.to_str())
}

clamp : I64, U64 -> U64
clamp = |i, n| i.max(0).to_u64_wrap().min(n - 1)

weight : F64 -> F64
weight = |distance| {
	var $w = 1 - distance / 180
	if $w < 0 {
		return 0
	}
	for _ in 0..<8 {
		$w = $w * $w
	}
	$w
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
