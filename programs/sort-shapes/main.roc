# Sort four shapes of input and checksum each result.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	for shape in [Random, Duplicates, Ascending, Descending] {
		var $x = 42.U64
		var $values = List.with_capacity(n)
		for i in 0..<n {
			$x = $x * 48271 % 2147483647
			value = match shape {
				Random => $x
				Duplicates => $x % 7
				Ascending => i
				Descending => n - i
			}
			$values = $values.append(value)
		}

		var $sum = 0.U64
		var $position = 1.U64
		for value in $values.sort() {
			$sum = $sum.plus_wrap(value.times_wrap($position))
			$position = $position + 1
		}
		Stdout.line!($sum.to_str())?
	}
	Ok({})
}
