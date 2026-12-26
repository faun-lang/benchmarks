# Enhance detail by interpolating eight Laplacian pyramids.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 42.U64
	var $gray = List.with_capacity(n * n)
	for y in 0..<n {
		for x in 0..<n {
			(s, r) = next($seed)
			$seed = s
			$gray = $gray.append(0.75 * ((x + y).to_f64() / (2 * n).to_f64()) + 0.25 * (r.shr_wrap(11).to_f64() / 9007199254740992))
		}
	}
	remap = List.from_iter(
		(-1792.I64..=1792).iter().map(
			|i| {
				t = i.to_f64() / 256
				t / (1 + t * t) / 7
			},
		),
	)
	var $input = [$gray]
	var $sizes = [n]
	for j in 1..<8.U64 {
		width = $sizes.get(j - 1)?
		$input = $input.append(down($input.get(j - 1)?, width))
		$sizes = $sizes.append((width + 1) // 2)
	}
	var $output = $sizes.map(|width| List.repeat(0.F64, width * width))
	for k in 0..<8.U64 {
		var $g = $gray.map(
			|v| {
				i = (v * 7 * 256).floor_to_u64_try().ok_or(0)
				v + remap.get(i + 256 * (7 - k)).ok_or(0)
			},
		)
		for j in 0..<8.U64 {
			width = $sizes.get(j)?
			coarse = if j < 7 {
				down($g, width)
			} else {
				[]
			}
			detail = if j < 7 {
				$g.map2(up(coarse, width), |a, b| a - b)
			} else {
				$g
			}
			layer = $output.get(j)?.map3(
				$input.get(j)?,
				detail,
				|old, v, d| {
					level = v * 7
					low = level.floor_to_u64_try().ok_or(0).min(6)
					above = level - low.to_f64()
					if k == low {
						old + (1 - above) * d
					} else if k == low + 1 {
						old + above * d
					} else {
						old
					}
				},
			)
			$output = $output.set(j, layer)?
			$g = coarse
		}
	}
	var $image = $output.get(7)?
	for j in (0..<7.U64).iter_rev() {
		$image = $output.get(j)?.map2(up($image, $sizes.get(j)?), F64.plus)
	}
	sum = $image.fold(0.U64, |acc, v| acc + (v.max(0).min(1) * 255 + 0.5).floor_to_u64_try().ok_or(0))
	Stdout.line!(sum.to_str())
}

filter : List(F64), U64, U64, U64, U64 -> F64
filter = |src, start, stride, i, n| {
	at = |j| src.get(start + j.min(n - 1) * stride).ok_or(0)
	(at((2 * i).max(1) - 1) + 3 * (at(2 * i) + at(2 * i + 1)) + at(2 * i + 2)) / 8
}

down : List(F64), U64 -> List(F64)
down = |image, n| {
	m = (n + 1) // 2
	var $rows = List.with_capacity(m * n)
	for y in 0..<m {
		for x in 0..<n {
			$rows = $rows.append(filter(image, x, n, y, n))
		}
	}
	var $out = List.with_capacity(m * m)
	for y in 0..<m {
		for x in 0..<m {
			$out = $out.append(filter($rows, y * n, 1, x, n))
		}
	}
	$out
}

stretch : List(F64), U64, U64, U64, U64 -> F64
stretch = |src, start, stride, i, m| {
	far = if i % 2 == 1 {
		(i // 2 + 1).min(m - 1)
	} else {
		(i // 2).max(1) - 1
	}
	0.75 * src.get(start + i // 2 * stride).ok_or(0) + 0.25 * src.get(start + far * stride).ok_or(0)
}

up : List(F64), U64 -> List(F64)
up = |image, n| {
	m = (n + 1) // 2
	var $rows = List.with_capacity(m * n)
	for y in 0..<m {
		for x in 0..<n {
			$rows = $rows.append(stretch(image, y * m, 1, x, m))
		}
	}
	var $out = List.with_capacity(n * n)
	for y in 0..<n {
		for x in 0..<n {
			$out = $out.append(stretch($rows, x, n, y, m))
		}
	}
	$out
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
