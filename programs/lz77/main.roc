# Compress generated log text and check the decompressed bytes.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	text = generate(n * 1048576)
	packed = compress(text)?
	if decompress(packed, text.len())? != text {
		return Err(Mismatch)
	}
	Stdout.line!(packed.len().to_str())
}

generate : U64 -> List(U8)
generate = |size| {
	phrase = "GET /api/v2/frame?engine=bitters&pass=deferred&page=".to_utf8()
	var $text = List.with_capacity(size)
	var $state = 0.U64
	while $text.len() < size {
		(s, r) = next($state)
		$state = s
		if r % 4 == 0 {
			for i in 0..<8.U8 {
				$text = $text.append(r.shr_wrap(8 * i).to_u8_wrap())
			}
		} else {
			$text = $text.concat(phrase).append('0' + (r // 4 % 10).to_u8_wrap()).append(10)
		}
	}
	$text.take_first(size)
}

literals : List(U8), List(U8), U64, U64 -> List(U8)
literals = |out, text, first, end| {
	var $i = first
	var $bytes = out
	while $i < end {
		len = (end - $i).min(128)
		$bytes = $bytes.append((len - 1).to_u8_wrap()).append_sublist(text, { start: $i, len })
		$i = $i + len
	}
	$bytes
}

compress : List(U8) -> Try(List(U8), [OutOfBounds])
compress = |text| {
	var $last = List.repeat(0.U64, 65536)
	var $out = []
	var $at = 0.U64
	var $start = 0.U64
	while $at + 4 <= text.len() {
		hash = U32.from_le_bytes(text, $at)?.times_wrap(2654435761).shr_wrap(16).to_u64()
		prev = $last.get(hash)?
		$last = $last.set(hash, $at)?
		distance = $at - prev
		var $len = 0.U64
		if distance > 0 and distance < 65536 {
			while $len < 131 and $at + $len < text.len() and text.get(prev + $len)? == text.get($at + $len)? {
				$len = $len + 1
			}
		}
		if $len < 4 {
			$at = $at + 1
		} else {
			$out = literals($out, text, $start, $at).append((124 + $len).to_u8_wrap()).append(distance.to_u8_wrap()).append((distance // 256).to_u8_wrap())
			$at = $at + $len
			$start = $at
		}
	}
	Ok(literals($out, text, $start, text.len()))
}

decompress : List(U8), U64 -> Try(List(U8), [OutOfBounds])
decompress = |input, size| {
	var $i = 0.U64
	var $out = List.with_capacity(size)
	while $i < input.len() {
		tag = input.get($i)?.to_u64()
		if tag < 128 {
			$out = $out.append_sublist(input, { start: $i + 1, len: tag + 1 })
			$i = $i + tag + 2
		} else {
			distance = U16.from_le_bytes(input, $i + 1)?.to_u64()
			for _ in 0..<(tag - 124) {
				b = $out.get($out.len() - distance)?
				$out = $out.append(b)
			}
			$i = $i + 3
		}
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
