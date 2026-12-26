# Suppress hot pixels, demosaic, colour correct and sharpen a Bayer image.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	raw = generate(n)
	p = (n - 4) // 2
	var $gr = List.with_capacity(p * p)
	var $red = List.with_capacity(p * p)
	var $blue = List.with_capacity(p * p)
	var $gb = List.with_capacity(p * p)
	for y in 0..<p {
		for x in 0..<p {
			i = (2 * y + 2) * n + 2 * x + 2
			$gr = $gr.append(suppress(raw, n, i))
			$red = $red.append(suppress(raw, n, i + 1))
			$blue = $blue.append(suppress(raw, n, i + n))
			$gb = $gb.append(suppress(raw, n, i + n + 1))
		}
	}
	gr = plane($gr)
	gb = plane($gb)
	red = plane($red)
	blue = plane($blue)
	var $green_r = List.repeat(0.U16, p * p)
	var $green_b = List.repeat(0.U16, p * p)
	for y in 1..<(p - 1) {
		for x in 1..<(p - 1) {
			i = y * p + x
			$green_r = $green_r.set(i, green(gb(i - p), gb(i), gr(i + 1), gr(i)))?
			$green_b = $green_b.set(i, green(gr(i + p), gr(i), gb(i - 1), gb(i)))?
		}
	}
	rg = plane($green_r)
	bg = plane($green_b)
	curve = List.from_iter((0..<1024.U64).iter().map(tone))
	m = n - 12
	var $image = List.repeat(0.U8, m * m * 3)
	for y in 2..<(p - 2) {
		for x in 2..<(p - 2) {
			i = y * p + x
			r_gr = gr(i) - avg(rg(i), rg(i - 1)) + avg(red(i - 1), red(i))
			b_gr = gr(i) - avg(bg(i), bg(i - p)) + avg(blue(i), blue(i - p))
			r_gb = gb(i) - avg(rg(i), rg(i + p)) + avg(red(i), red(i + p))
			b_gb = gb(i) - avg(bg(i), bg(i + 1)) + avg(blue(i), blue(i + 1))
			r_b = diagonal(red, rg, bg(i), i, i + p - 1, i - 1, i + p)
			b_r = diagonal(blue, bg, rg(i), i, i - p + 1, i + 1, i - p)
			out = ((2 * y - 4) * m + 2 * x - 4) * 3
			$image = put($image, out, curve, r_gr, gr(i), b_gr)?
			$image = put($image, out + 3, curve, red(i), rg(i), b_r)?
			$image = put($image, out + 3 * m, curve, r_b, bg(i), blue(i))?
			$image = put($image, out + 3 * m + 3, curve, r_gb, gb(i), b_gb)?
		}
	}

	image = $image
	at = |i| image.get(i).ok_or(0).to_i32()
	blur = |i| avg(avg(at(i - 3 * m), at(i + 3 * m)), at(i))
	var $sums = [0.U64, 0, 0]
	var $hash = 0xcbf29ce484222325.U64
	for y in 1..<(m - 1) {
		for x in 1..<(m - 1) {
			for c in 0..<3.U64 {
				i = (y * m + x) * 3 + c
				unsharp = avg(avg(blur(i - 3), blur(i + 3)), blur(i))
				v = (2 * at(i) - unsharp).max(0).min(255).to_u64_wrap()
				$sums = $sums.update(c, |s| s + v)?
				$hash = $hash.bitwise_xor(v).times_wrap(0x100000001b3)
			}
		}
	}
	totals = Str.join_with($sums.map(U64.to_str), " ")
	Stdout.line!("${totals}\n${$hash.to_str()}")
}

generate : U64 -> List(U16)
generate = |n| {
	var $raw = List.with_capacity(n * n)
	var $seed = 0.U64
	for y in 0..<n {
		for x in 0..<n {
			(s, r) = next($seed)
			$seed = s
			gradient = if x % 2 == y % 2 {
				768 * y // n
			} else if y % 2 == 0 {
				768 * x // n
			} else {
				384 * (x + y) // n
			}
			tile = (x // 32 + y // 32) % 2 * 160
			value = if r.shr_wrap(54) == 0 {
				1023
			} else {
				32 + gradient + tile + r % 64
			}
			$raw = $raw.append(value.to_u16_wrap())
		}
	}
	$raw
}

suppress : List(U16), U64, U64 -> U16
suppress = |raw, n, i| {
	at = |j| raw.get(j).ok_or(0)
	brightest = at(i - 2).max(at(i + 2)).max(at(i - 2 * n)).max(at(i + 2 * n))
	at(i).min(brightest)
}

plane : List(U16) -> (U64 -> I32)
plane = |data| |i| data.get(i).ok_or(0).to_i32()

avg : I32, I32 -> I32
avg = |a, b| (a + b + 1) // 2

green : I32, I32, I32, I32 -> U16
green = |a, b, c, d| {
	v = if (c - d).abs() < (a - b).abs() {
		avg(c, d)
	} else {
		avg(a, b)
	}
	v.to_u16_wrap()
}

diagonal = |color, g, center, a, b, c, d| {
	(i, j) = if I32.abs(color(a) - color(b)) < I32.abs(color(c) - color(d)) {
		(a, b)
	} else {
		(c, d)
	}
	center - avg(g(i), g(j)) + avg(color(i), color(j))
}

tone : U64 -> U8
tone = |v| {
	if v <= 25 {
		return 0
	}
	b = 2 - (2.F64).sqrt()
	a = 2 - 2 * b
	g = ((v - 25).to_f64() / 998).sqrt()
	z = if g > 0.5 {
		h = 1 - g
		1 - (a * h * h + b * h)
	} else {
		a * g * g + b * g
	}
	(z * 255 + 0.5).floor_to_u8_try().ok_or(0)
}

matrix : List((I32, I32, I32, I32))
matrix = [(548, -103, 7, -10220), (-96, 373, 61, -7254), (-30, -260, 882, -5562)]

put : List(U8), U64, List(U8), I32, I32, I32 -> Try(List(U8), [OutOfBounds])
put = |image, index, curve, r, g, b| {
	var $out = image
	for (i, (x, y, z, offset)) in matrix.iter().with_index() {
		v = (offset + x * r + y * g + z * b).shr_wrap(8)
		$out = $out.set(index + i, curve.get(v.max(0).min(1023).to_u64_wrap())?)?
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
