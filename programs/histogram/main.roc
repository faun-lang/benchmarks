# Equalize frame luminance through a cumulative histogram.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 42.U64
	var $red = 0.U64
	var $green = 0.U64
	var $blue = 0.U64
	for _ in 0..<n {
		var $pixels = List.with_capacity(512 * 512)
		for y in 0..<512.U64 {
			for x in 0..<512.U64 {
				(s, r) = next($seed)
				$seed = s
				$pixels = $pixels.append({
					red: (x * 192 // 512 + r % 64).to_u8_wrap(),
					green: (y * 192 // 512 + r.shr_wrap(8) % 64).to_u8_wrap(),
					blue: ((x + y) * 96 // 512 + r.shr_wrap(16) % 64).to_u8_wrap(),
				})
			}
		}
		var $cdf = List.repeat(0.U64, 256)
		for p in $pixels {
			$cdf = $cdf.update(byte(luma(p)), |v| v + 1)?
		}
		for i in 1..<256.U64 {
			prev = $cdf.get(i - 1)?
			$cdf = $cdf.update(i, |v| v + prev)?
		}
		for p in $pixels {
			y = luma(p)
			cr = (p.red.to_f64() - y) * 0.713 + 128
			cb = (p.blue.to_f64() - y) * 0.564 + 128
			eq = $cdf.get(byte(y))?.to_f64() * (255.F64 / 262144)
			$red = $red + byte(eq + (cr - 128) * 1.4)
			$green = $green + byte(eq - 0.343 * (cb - 128) - 0.711 * (cr - 128))
			$blue = $blue + byte(eq + 1.765 * (cb - 128))
		}
	}
	Stdout.line!("${$red.to_str()} ${$green.to_str()} ${$blue.to_str()}")
}

luma : { red : U8, green : U8, blue : U8 } -> F64
luma = |p| 0.299 * p.red.to_f64() + 0.587 * p.green.to_f64() + 0.114 * p.blue.to_f64()

byte : F64 -> U64
byte = |v| v.max(0).min(255).floor_to_u64_try().ok_or(0)

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
