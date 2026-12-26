# Count words and print the twenty most frequent.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $counts = Dict.empty()
	for! item in Stdin.lines() {
		for word in words(item?) {
			$counts = $counts.update(word, |old| Ok(old.ok_or(0.U64) + 1))
		}
	}
	Stdout.line!("${$counts.len().to_str()} words")?
	entries = $counts.to_list().sort_with(
		|(a, x), (b, y)| if x == y {
			alphabetical(a, b)
		} else {
			y.order_relative_to(x)
		},
	)
	for (word, count) in entries.take_first(20) {
		Stdout.line!("${count.to_str()}\t${word}")?
	}
	Ok({})
}

words : Str -> List(Str)
words = |line| line.with_ascii_lowercased().to_utf8()
	.split_if(|c| c < 128 and (c < 'a' or c > 'z'))
	.drop_if(List.is_empty)
	.map(|bytes| Str.from_utf8(bytes).ok_or(""))

alphabetical : Str, Str -> [Before, Same, After]
alphabetical = |a, b| {
	left = a.to_utf8()
	right = b.to_utf8()
	for i in 0..<left.len().min(right.len()) {
		x = left.get(i).ok_or(0)
		y = right.get(i).ok_or(0)
		if x != y {
			return x.order_relative_to(y)
		}
	}
	left.len().order_relative_to(right.len())
}
