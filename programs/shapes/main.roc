# Sum the areas of the shapes and count malformed lines.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $total = 0.U64
	var $bad = 0.U64
	for! item in Stdin.lines() {
		match parse(item?) {
			Ok(shape) => {
				$total = $total + area(shape)
			}
			Err(_) => {
				$bad = $bad + 1
			}
		}
	}
	Stdout.line!("total area ${$total.to_str()}\nbad lines ${$bad.to_str()}")
}

Shape := [Square(U64), Rectangle(U64, U64), Triangle(U64, U64)]

parse : Str -> Try(Shape, [BadNumStr, Malformed])
parse = |line| match line.split_on(" ") {
	["square", s] => Ok(Square(U64.from_str(s)?))
	["rectangle", w, h] => Ok(Rectangle(U64.from_str(w)?, U64.from_str(h)?))
	["triangle", b, h] => Ok(Triangle(U64.from_str(b)?, U64.from_str(h)?))
	_ => Err(Malformed)
}

area : Shape -> U64
area = |shape| match shape {
	Square(s) => s * s
	Rectangle(w, h) => w * h
	Triangle(b, h) => b * h // 2
}
