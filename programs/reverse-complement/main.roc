# Reverse and complement each FASTA record.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $table = List.with_capacity(256)
	for i in 0..<256.U64 {
		$table = $table.append(i.to_u8_wrap())
	}
	bases = "ACGTUMRWSYKVHDBN"
	complements = "TGCAAKYWSRMBDHVN".to_utf8()
	for spelling in [bases, bases.with_ascii_lowercased()] {
		for (i, letter) in spelling.iter_utf8().with_index() {
			$table = $table.set(letter.to_u64(), complements.get(i)?)?
		}
	}

	var $record = []
	for! item in Stdin.lines() {
		line = item?
		if line.starts_with(">") {
			write_record!($record, $table)?
			$record = []
			Stdout.line!(line)?
		} else {
			$record = $record.concat(line.to_utf8())
		}
	}
	write_record!($record, $table)
}

write_record! = |record, table| {
	var $line = List.with_capacity(61)
	for base in record.iter_rev() {
		$line = $line.append(table.get(base.to_u64())?)
		if $line.len() == 60 {
			Stdout.write_bytes!($line.append(10))?
			$line = []
		}
	}
	if !$line.is_empty() {
		Stdout.write_bytes!($line.append(10))?
	}
	Ok({})
}
