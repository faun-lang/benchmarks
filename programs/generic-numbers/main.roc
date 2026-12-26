# Sum polynomial values using three kinds of arithmetic.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	integers = evaluate(n, |x| x, 0.U64, U64.plus_wrap, U64.times_wrap)
	doubles = evaluate(n, |x| x.shr_wrap(11).to_f64() / 9007199254740992 * 2 - 1, 0.F64, F64.plus, F64.times)
	Modular(total) = evaluate(n, modular, Modular(0), add_mod, mul_mod)
	Stdout.line!("integers ${integers.to_str()}\ndoubles ${fixed(doubles)?}\nmodular ${total.to_str()}")
}

Modular := [Modular(U64)]

modular : U64 -> Modular
modular = |x| Modular(x % 1000000007)

add_mod : Modular, Modular -> Modular
add_mod = |Modular(a), Modular(b)| modular(a + b)

mul_mod : Modular, Modular -> Modular
mul_mod = |Modular(a), Modular(b)| modular(a * b)

horner = |coefficients, x, zero, add, mul| List.iter_rev(coefficients).fold(zero, |p, c| add(mul(p, x), c))

evaluate = |n, convert, zero, add, mul| {
	var $state = 0.U64
	var $values = List.with_capacity(n + 64)
	for _ in 0..<(n + 64) {
		(s, r) = next($state)
		$state = s
		$values = $values.append(convert(r))
	}
	coefficients = $values.take_first(64)
	$values.drop_first(64).fold(zero, |sum, x| add(sum, horner(coefficients, x, zero, add, mul)))
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}

fixed : F64 -> Try(Str, [OutOfRange])
fixed = |value| {
	sign = if value < 0 {
		"-"
	} else {
		""
	}
	scaled = (value.abs() * 1000000000).round_to_u64_try()?
	digits = (scaled % 1000000000).to_str()
	padding = "0".repeat(9 - digits.count_utf8_bytes())
	Ok("${sign}${(scaled // 1000000000).to_str()}.${padding}${digits}")
}
