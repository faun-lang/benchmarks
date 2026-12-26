# Write three FASTA records, wrapping each at sixty bases.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	Stdout.line!(">ONE Homo sapiens alu")?
	var $one = List.with_capacity(2 * n)
	for i in 0..<(2 * n) {
		$one = $one.append(alu.get(i % alu.len())?)
	}
	write_record!($one)?

	Stdout.line!(">TWO IUB ambiguity codes")?
	(seed, two) = draw(3 * n, 42, iub)
	write_record!(two)?

	Stdout.line!(">THREE Homo sapiens frequency")?
	(_, three) = draw(5 * n, seed, human)
	write_record!(three)
}

alu = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGGGAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGACCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAATACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCAGCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGGAGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCCAGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA".to_utf8()

iub : List((U8, F64))
iub = [('a', 0.27), ('c', 0.12), ('g', 0.12), ('t', 0.27)].concat(
	"BDHKMNRSVWY".to_utf8().map(|base| (base, 0.02)),
)

human : List((U8, F64))
human = [('a', 0.3029549426680), ('c', 0.1979883004921), ('g', 0.1975473066391), ('t', 0.3015094502008)]

draw : U64, U64, List((U8, F64)) -> (U64, List(U8))
draw = |n, seed, table| {
	var $state = seed
	var $bases = List.with_capacity(n)
	for _ in 0..<n {
		$state = ($state * 3877 + 29573) % 139968
		$bases = $bases.append(pick(table, $state.to_f64() / 139968))
	}
	($state, $bases)
}

pick : List((U8, F64)), F64 -> U8
pick = |table, fraction| {
	var $left = fraction
	for (base, probability) in table {
		$left = $left - probability
		if $left < 0 {
			return base
		}
	}
	match table.last() {
		Ok((base, _)) => base
		Err(_) => crash "Empty probability table"
	}
}

write_record! = |bases| {
	var $record = []
	for (i, base) in bases.iter().with_index() {
		$record = $record.append(base)
		if i % 60 == 59 {
			$record = $record.append(10)
		}
	}
	if bases.len() % 60 != 0 {
		$record = $record.append(10)
	}
	Stdout.write_bytes!($record)
}
