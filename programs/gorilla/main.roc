# Pack a time series into words and check the decoded samples.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 0.U64
	var $time = 1700000000.U64
	var $eighths = 80000.I64
	var $samples = List.with_capacity(n)
	for _ in 0..<n {
		(t, r) = next($seed)
		(u, s) = next(t)
		$seed = u
		gap = if r % 16 < 12 {
			60
		} else if r % 16 < 15 {
			40 + r // 16 % 41
		} else {
			60 + r // 16 % 4000
		}
		$time = $time + gap
		if s % 4 != 0 {
			$eighths = $eighths + (s // 4 % 33).to_i64_wrap() - 16
		}
		$samples = $samples.append({ time: $time, value: $eighths.to_f64() / 8 })
	}
	bits = compress($samples)?
	restored = decompress(bits.words, n)?
	if restored != $samples {
		return Err(Mismatch)
	}
	checksum = restored.fold(0.U64, |sum, x| sum.plus_wrap(x.time.bitwise_xor(x.value.to_bits())))
	Stdout.line!("${bits.length.to_str()}\n${checksum.to_str()}")
}

Sample : { time : U64, value : F64 }

Bits : { words : List(U64), length : U64 }

# Fill the high bits first. A field may straddle two words.
put : Bits, U64, U8 -> Try(Bits, [OutOfBounds])
put = |{ words, length }, value, width| {
	free = 64 - (length % 64).to_u8_wrap()
	field = value.bitwise_and((0xffffffffffffffff.U64).shr_wrap(64 - width))
	var $words = words
	if free == 64 {
		$words = $words.append(0)
	}
	high = if width > free {
		field.shr_wrap(width - free)
	} else {
		field.shl_wrap(free - width)
	}
	$words = $words.update(length // 64, |w| w.bitwise_or(high))?
	if width > free {
		$words = $words.append(field.shl_wrap(64 - (width - free)))
	}
	Ok({ words: $words, length: length + width.to_u64() })
}

get : List(U64), U64, U8 -> U64
get = |words, pos, width| {
	offset = (pos % 64).to_u8_wrap()
	high = words.get(pos // 64).ok_or(0).shl_wrap(offset)
	if width <= 64 - offset {
		return high.shr_wrap(64 - width)
	}
	low = words.get(pos // 64 + 1).ok_or(0).shr_wrap(64 - offset)
	high.bitwise_or(low).shr_wrap(64 - width)
}

compress = |samples| {
	var $prev = List.first(samples)?
	var $bits = { words: [$prev.time, $prev.value.to_bits()], length: 128.U64 }
	var $delta = 0.I64
	var $leading = 64.U8
	var $trailing = 64.U8
	for sample in samples.drop_first(1) {
		delta = (sample.time - $prev.time).to_i64_wrap()
		d = delta - $delta
		$delta = delta
		if d == 0 {
			$bits = put($bits, 0, 1)?
		} else {
			(prefix, size, width) = if d >= -63 and d <= 64 {
				(2, 2, 7)
			} else if d >= -255 and d <= 256 {
				(6, 3, 9)
			} else if d >= -2047 and d <= 2048 {
				(14, 4, 12)
			} else {
				(15, 4, 32)
			}
			$bits = put(put($bits, prefix, size)?, d.to_u64_wrap(), width)?
		}
		xor = sample.value.to_bits().bitwise_xor($prev.value.to_bits())
		if xor == 0 {
			$bits = put($bits, 0, 1)?
		} else {
			l = xor.count_leading_zero_bits().min(31)
			t = xor.count_trailing_zero_bits()
			if l >= $leading and t >= $trailing {
				$bits = put($bits, 2, 2)?
			} else {
				$leading = l
				$trailing = t
				$bits = put(put(put($bits, 3, 2)?, l.to_u64(), 5)?, (64 - l - t).to_u64(), 6)?
			}
			$bits = put($bits, xor.shr_wrap($trailing), 64 - $leading - $trailing)?
		}
		$prev = sample
	}
	Ok($bits)
}

decompress : List(U64), U64 -> Try(List(Sample), [OutOfBounds])
decompress = |words, n| {
	var $time = words.get(0)?
	var $value = words.get(1)?
	var $samples = [{ time: $time, value: F64.from_bits($value) }]
	var $pos = 128.U64
	var $delta = 0.U64
	var $width = 0.U8
	var $trailing = 0.U8
	for _ in 1..<n {
		var $ones = 0.U8
		while $ones < 4 and get(words, $pos, 1) == 1 {
			$ones = $ones + 1
			$pos = $pos + 1
		}
		if $ones < 4 {
			$pos = $pos + 1
		}
		if $ones > 0 {
			width = match $ones {
				1 => 7
				2 => 9
				3 => 12
				_ => 32
			}
			field = get(words, $pos, width)
			limit = (1.U64).shl_wrap(width)
			d = if field > limit // 2 {
				field.minus_wrap(limit)
			} else {
				field
			}
			$delta = $delta.plus_wrap(d)
			$pos = $pos + width.to_u64()
		}
		$time = $time + $delta
		changed = get(words, $pos, 1)
		$pos = $pos + 1
		if changed == 1 {
			new = get(words, $pos, 1)
			$pos = $pos + 1
			if new == 1 {
				leading = get(words, $pos, 5).to_u8_wrap()
				len = get(words, $pos + 5, 6).to_u8_wrap()
				$width = if len == 0 {
					64
				} else {
					len
				}
				$trailing = 64 - leading - $width
				$pos = $pos + 11
			}
			$value = $value.bitwise_xor(get(words, $pos, $width).shl_wrap($trailing))
			$pos = $pos + $width.to_u64()
		}
		$samples = $samples.append({ time: $time, value: F64.from_bits($value) })
	}
	Ok($samples)
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
