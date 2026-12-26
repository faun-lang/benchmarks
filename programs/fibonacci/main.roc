# Compute a Fibonacci number by direct recursion.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	Stdout.line!(fib(n).to_str())
}

fib : U64 -> U64
fib = |n| if n < 2 {
	n
} else {
	fib(n - 1) + fib(n - 2)
}
