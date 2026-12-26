# Group purchases by customer and by item name length.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $purchases = []
	for! line in Stdin.lines() {
		match line?.split_on(" ") {
			[customer, item, amount] => {
				$purchases = $purchases.append({ customer, item, cents: U64.from_str(amount)? })
			}
			_ => {
				return Err(Malformed)
			}
		}
	}
	spending = group_by($purchases, |p| p.customer).to_list()
		.map(|(customer, items)| (customer, items.map(|p| p.cents).sum()))
		.sort_with(
			|(a, x), (b, y)| if x == y {
				alphabetical(a, b)
			} else {
				y.order_relative_to(x)
			},
		)
	for (name, total) in spending.take_first(3) {
		Stdout.line!("${name} spent ${total.to_str()}")?
	}
	lengths = group_by($purchases, |p| p.item.count_utf8_bytes())
	for (length, items) in lengths.to_list().sort_by(|(length, _)| length) {
		Stdout.line!("${items.len().to_str()} items of ${length.to_str()} letters")?
	}
	Ok({})
}

# Take the group out before appending so that the dictionary no longer
# holds a reference to the list being extended.
group_by = |items, key| {
	var $groups = Dict.empty()
	for item in items {
		k = key(item)
		group = $groups.get(k).ok_or([])
		$groups = $groups.remove(k)
		$groups = $groups.insert(k, group.append(item))
	}
	$groups
}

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
