# Encode runs of repeated letters on each input line.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	for! item in Stdin.lines() {
		var $text = item?.to_utf8()
		var $out = []
		while !$text.is_empty() {
			letter = $text.first()?
			count = $text.keep_while(|b| b == letter).len()
			$out = $out.append(letter).concat(count.to_str().to_utf8())
			$text = $text.drop_first(count)
		}
		Stdout.write_bytes!($out.append(10))?
	}
	Ok({})
}
