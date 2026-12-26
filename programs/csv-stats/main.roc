# Compute the mean and population standard deviation of each column.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	names = Stdin.line!()?.split_on(",").drop_first(2)
	var $columns = List.repeat([], names.len())
	for! item in Stdin.lines() {
		fields = item?.split_on(",").drop_first(2)
		for (i, field) in fields.iter().with_index() {
			if !field.is_empty() {
				value = F64.from_str(field)?
				$columns = $columns.update(i, |column| column.append(value))?
			}
		}
	}
	for (i, name) in names.iter().with_index() {
		xs = $columns.get(i)?
		count = xs.len().to_f64()
		mean = xs.sum() / count
		variance = xs.fold(0.F64, |sum, x| sum + (x - mean) * (x - mean)) / count
		Stdout.line!("${name} mean ${fixed(mean)?} sd ${fixed(variance.sqrt())?} of ${xs.len().to_str()}")?
	}
	Ok({})
}

fixed : F64 -> Try(Str, [OutOfRange])
fixed = |value| {
	sign = if value < 0 {
		"-"
	} else {
		""
	}
	scaled = (value.abs() * 1000).round_to_u64_try()?
	digits = (scaled % 1000).to_str()
	padding = "0".repeat(3 - digits.count_utf8_bytes())
	Ok("${sign}${(scaled // 1000).to_str()}.${padding}${digits}")
}
