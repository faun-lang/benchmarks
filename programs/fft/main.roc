# Transform complex signals with radix-two butterflies.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	size = 262144.U64
	var $re = 0.F64
	var $im = 0.F64
	for p in 0..<n {
		var $signal = List.with_capacity(size)
		for i in 0..<size {
			re = (((73 * i + 31 * p + 19) % 1024).to_f64() - 512) / 512
			im = (((19 * i + 97 * p + 7) % 1024).to_f64() - 512) / 1024
			$signal = $signal.append({ re, im })
		}
		spectrum = fft($signal)?
		var $index = 0.U64
		while $index < size {
			z = spectrum.get($index)?
			$re = $re + z.re
			$im = $im + z.im
			$index = $index + 17
		}
	}
	Stdout.line!("${fixed($re)?} ${fixed($im)?}")
}

Complex : { re : F64, im : F64 }

mul : Complex, Complex -> Complex
mul = |a, b| { re: a.re * b.re - a.im * b.im, im: a.re * b.im + a.im * b.re }

fft : List(Complex) -> Try(List(Complex), [OutOfBounds])
fft = |signal| {
	size = signal.len()
	var $x = signal
	var $j = 0.U64
	for i in 1..<size {
		var $bit = size // 2
		while $j.bitwise_and($bit) != 0 {
			$j = $j.bitwise_xor($bit)
			$bit = $bit // 2
		}
		$j = $j.bitwise_xor($bit)
		if i < $j {
			$x = $x.swap(i, $j)?
		}
	}
	var $len = 2.U64
	while $len <= size {
		angle = -2 * F64.pi / $len.to_f64()
		turn = { re: angle.cos(), im: angle.sin() }
		half = $len // 2
		for block in 0..<(size // $len) {
			var $w = { re: 1.F64, im: 0.F64 }
			for k in 0..<half {
				i = block * $len + k
				a = $x.get(i)?
				b = mul($x.get(i + half)?, $w)
				$x = $x.set(i, { re: a.re + b.re, im: a.im + b.im })?
				$x = $x.set(i + half, { re: a.re - b.re, im: a.im - b.im })?
				$w = mul($w, turn)
			}
		}
		$len = 2 * $len
	}
	Ok($x)
}

fixed : F64 -> Try(Str, [OutOfRange])
fixed = |value| {
	sign = if value < 0 {
		"-"
	} else {
		""
	}
	scaled = (value.abs() * 1000000).round_to_u64_try()?
	digits = (scaled % 1000000).to_str()
	padding = "0".repeat(6 - digits.count_utf8_bytes())
	Ok("${sign}${(scaled // 1000000).to_str()}.${padding}${digits}")
}
