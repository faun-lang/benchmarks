# Draw the Mandelbrot set in binary PBM format.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	Stdout.line!("P4\n${n.to_str()} ${n.to_str()}")?
	for y in 0..<n {
		ci = 2 * y.to_f64() / n.to_f64() - 1
		var $row = List.with_capacity((n + 7) // 8)
		for byte in 0..<((n + 7) // 8) {
			var $bits = 0.U8
			for bit in 0..<8 {
				x = 8 * byte + bit
				$bits = $bits * 2
				if x < n and inside(2 * x.to_f64() / n.to_f64() - 1.5, ci) {
					$bits = $bits + 1
				}
			}
			$row = $row.append($bits)
		}
		Stdout.write_bytes!($row)?
	}
	Ok({})
}

inside : F64, F64 -> Bool
inside = |cr, ci| {
	var $zr = 0.F64
	var $zi = 0.F64
	var $tr = 0.F64
	var $ti = 0.F64
	for _ in 0..<50 {
		$zi = 2 * $zr * $zi + ci
		$zr = $tr - $ti + cr
		$tr = $zr * $zr
		$ti = $zi * $zi
		if $tr + $ti > 4 {
			return False
		}
	}
	True
}
