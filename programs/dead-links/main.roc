# Follow each address through redirects to a page or a dead link.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $site = Dict.empty()
	for! line in Stdin.lines() {
		{ before, after } = line?.split_first(" ")?
		$site = $site.insert(before, after)
	}
	var $pages = 0.U64
	var $total = 0.U64
	var $longest = 0.U64
	for (_, target) in $site.iter() {
		(hops, found) = follow($site, target, 0)
		if found {
			$pages = $pages + 1
		}
		$total = $total + hops
		$longest = $longest.max(hops)
	}
	Stdout.line!("addresses ${$site.len().to_str()}\npages reached ${$pages.to_str()}\ndead ${($site.len() - $pages).to_str()}\nredirects followed ${$total.to_str()}\nlongest ${$longest.to_str()}")
}

follow : Dict(Str, Str), Str, U64 -> (U64, Bool)
follow = |site, target, hops| if target == "-" {
	(hops, True)
} else {
	match site.get(target) {
		Ok(next) => follow(site, next, hops + 1)
		Err(_) => (hops + 1, False)
	}
}
