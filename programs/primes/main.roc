# Count primes below a limit with the sieve of Eratosthenes.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $prime = List.repeat(True, n)
	var $p = 2.U64
	while $p * $p < n {
		if $prime.get($p)? {
			var $multiple = $p * $p
			while $multiple < n {
				$prime = $prime.set($multiple, False)?
				$multiple = $multiple + $p
			}
		}
		$p = $p + 1
	}
	count = $prime.drop_first(2).count_if(|x| x)
	Stdout.line!("${count.to_str()} primes below ${n.to_str()}")
}
