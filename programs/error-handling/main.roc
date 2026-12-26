# Price valid orders and explain each rejected order.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.File
import pf.Path
import pf.Stderr

main! = |args| {
	name = args.first()?.to_str_try()?
	reader = match File.open_reader!(Path.utf8(name)) {
		Ok(file) => file
		Err(_) => {
			Stderr.line!("can't open ${name}")?
			return Err(Exit(1))
		}
	}
	var $total = 0.U64
	for! (i, line) in reader.lines().with_index() {
		match price(line?) {
			Ok(value) => {
				$total = $total + value
			}
			Err(problem) => Stdout.line!("order ${(i + 1).to_str()}: ${explain(problem)}")?
		}
	}
	Stdout.line!("total ${$total.to_str()}")
}

number = |text| U64.from_str(text).map_err(|_| BadNumber(text))

price = |line| match Str.split_on(line, " ") {
	[name, count, cost] => {
		stock = match name {
			"apple" => 50
			"banana" => 80
			"cherry" => 100
			_ => {
				return Err(Unknown(name))
			}
		}
		quantity = number(count)?
		each = number(cost)?
		if quantity > stock {
			Err(Short(name))
		} else {
			Ok(quantity * each)
		}
	}
	_ => Err(Malformed)
}

explain = |problem| match problem {
	Malformed => "not an order"
	Unknown(name) => "no such item as ${name}"
	BadNumber(word) => "${word} is not a number"
	Short(name) => "not enough of ${name}"
}
