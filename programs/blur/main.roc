# Blur a grayscale image back and forth with a three-by-three kernel.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $state = 12345.U64
	var $a = List.with_capacity(n * n)
	for _ in 0..<(n * n) {
		$state = $state.bitwise_xor($state.shl_wrap(13))
		$state = $state.bitwise_xor($state.shr_wrap(7))
		$state = $state.bitwise_xor($state.shl_wrap(17))
		$a = $a.append($state.to_u8_wrap())
	}
	var $b = List.repeat(0.U8, n * n)
	for _ in 0..<32 {
		$b = blur($a, $b, n)?
		$a = blur($b, $a, n)?
	}
	sum = $a.fold(0.U64, |total, p| total + p.to_u64())
	Stdout.line!(sum.to_str())
}

blur : List(U8), List(U8), U64 -> Try(List(U8), [OutOfBounds])
blur = |src, dst, n| {
	var $out = dst
	pixel = |i| src.get(i).ok_or(0).to_u32()
	for y in 1..<(n - 1) {
		for x in 1..<(n - 1) {
			i = y * n + x
			sides = pixel(i - 1) + pixel(i + 1) + pixel(i - n) + pixel(i + n)
			corners = pixel(i - n - 1) + pixel(i - n + 1) + pixel(i + n - 1) + pixel(i + n + 1)
			$out = $out.set(i, ((4 * pixel(i) + 2 * sides + corners) // 16).to_u8_wrap())?
		}
	}
	Ok($out)
}
