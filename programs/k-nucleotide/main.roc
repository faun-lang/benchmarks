# Count overlapping runs in the third FASTA record with rolling two-bit keys.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $reading = False
	var $bases = []
	for! item in Stdin.lines() {
		line = item?
		if line.starts_with(">") {
			if $reading {
				break
			}
			$reading = line.starts_with(">THREE")
		} else if $reading {
			for byte in line.iter_utf8() {
				$bases = $bases.append(code(byte))
			}
		}
	}

	for k in [1.U64, 2] {
		counts = frequencies($bases, k)
		total = $bases.len() - k + 1
		for (key, count) in counts.to_list().sort_with(by_frequency) {
			var $letters = []
			for i in 0..<k {
				shift = (2 * (k - i - 1)).to_u8_wrap()
				$letters = $letters.append("ACGT".to_utf8().get(key.shr_wrap(shift) % 4)?)
			}
			run = Str.from_utf8($letters)?
			scaled = (count.to_f64() * 100000 / total.to_f64()).round_to_u64_try()?
			digits = (scaled % 1000).to_str()
			pad = "0".repeat(3 - digits.count_utf8_bytes())
			Stdout.line!("${run} ${(scaled // 1000).to_str()}.${pad}${digits}")?
		}
		Stdout.line!("")?
	}
	for run in ["GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"] {
		counts = frequencies($bases, run.count_utf8_bytes())
		key = run.to_utf8().fold(0.U64, |acc, b| acc * 4 + code(b).to_u64())
		count = counts.get(key).ok_or(0)
		Stdout.line!("${count.to_str()}\t${run}")?
	}
	Ok({})
}

code : U8 -> U8
code = |byte|
	match byte {
		'a' | 'A' => 0
		'c' | 'C' => 1
		'g' | 'G' => 2
		't' | 'T' => 3
		_ => crash "Unknown base"
	}

frequencies : List(U8), U64 -> Dict(U64, U64)
frequencies = |bases, k| {
	mask = (1.U64).shl_wrap((2 * k).to_u8_wrap()) - 1
	var $key = 0.U64
	var $counts = Dict.empty()
	for (i, base) in bases.iter().with_index() {
		$key = ($key * 4 + base.to_u64()).bitwise_and(mask)
		if i + 1 >= k {
			$counts = $counts.update($key, |old| Ok(old.ok_or(0) + 1))
		}
	}
	$counts
}

by_frequency : (U64, U64), (U64, U64) -> [Before, Same, After]
by_frequency = |(a, ca), (b, cb)|
	if ca == cb {
		a.order_relative_to(b)
	} else {
		cb.order_relative_to(ca)
	}
