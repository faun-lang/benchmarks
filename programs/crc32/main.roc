# Compute a reflected CRC with a byte lookup table.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	table = List.from_iter((0..<256.U32).iter().map(entry))
	var $bytes = List.with_capacity(1048576)
	var $state = 0.U64
	for _ in 0..<131072 {
		(s, r) = next($state)
		$state = s
		for j in 0..<8.U8 {
			$bytes = $bytes.append(r.shr_wrap(8 * j).to_u8_wrap())
		}
	}
	var $crc = 0.U32
	for i in 0..<n {
		$crc = 0xffffffff
		for byte in $bytes {
			index = $crc.bitwise_xor(byte.to_u32()) % 256
			$crc = table.get(index.to_u64())?.bitwise_xor($crc.shr_wrap(8))
		}
		$crc = $crc.bitwise_xor(0xffffffff)
		mask = $crc.to_u8_wrap().bitwise_or(1)
		$bytes = $bytes.update(i % $bytes.len(), |b| b.bitwise_xor(mask))?
	}
	var $hex = []
	for j in 0..<8.U8 {
		digit = $crc.shr_wrap(28 - j * 4) % 16
		$hex = $hex.append("0123456789abcdef".to_utf8().get(digit.to_u64())?)
	}
	Stdout.write_bytes!($hex.append(10))
}

entry : U32 -> U32
entry = |index| {
	var $c = index
	for _ in 0..<8 {
		$c = $c.shr_wrap(1).bitwise_xor(
			if $c % 2 == 1 {
				0xedb88320
			} else {
				0
			},
		)
	}
	$c
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
