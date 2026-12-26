# Pack signed integers into base-128 varints and read them back.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $s = 1.I64
	var $bytes = []
	for _ in 0..<n {
		$s = $s * 48271 % 2147483647
		width = (1.I64).shl_wrap((1 + $s % 31).to_u8_wrap())
		x = $s % width - width // 2
		zigzag = if x >= 0 {
			2 * x
		} else {
			-2 * x - 1
		}
		var $v = zigzag.to_u32_wrap()
		while $v >= 128 {
			$bytes = $bytes.append(($v % 128 + 128).to_u8_wrap())
			$v = $v.shr_wrap(7)
		}
		$bytes = $bytes.append($v.to_u8_wrap())
	}

	var $value = 0.I64
	var $shift = 0.U8
	var $sum = 0.I64
	var $byte_sum = 0.U64
	for byte in $bytes {
		$byte_sum = $byte_sum + byte.to_u64()
		$value = $value + (byte % 128).to_i64().shl_wrap($shift)
		if byte < 128 {
			half = $value // 2
			$sum = $sum + (
				if $value % 2 == 0 {
					half
				} else {
					-half - 1
				}
			)
			$value = 0
			$shift = 0
		} else {
			$shift = $shift + 7
		}
	}
	Stdout.line!("${$bytes.len().to_str()} ${$byte_sum.to_str()} ${$sum.to_str()}")
}
