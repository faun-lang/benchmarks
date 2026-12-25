"""Print the input of one of the cases, the same every time."""

import random
import sys


def ledger(chance):
    """A price, a quantity and a tax rate on each line."""
    for _ in range(20_000):
        price = f"{chance.randrange(1, 500_000) / 100:.2f}"
        print(price, chance.randrange(1, 40), chance.choice(["0.21", "0.09", "0.0825"]))


def convert(chance):
    """An amount and an exchange rate on each line."""
    for _ in range(20_000):
        print(f"{chance.randrange(1, 10**9) / 100:.2f}", f"{chance.uniform(0.5, 200):.4f}")


def long_text(chance):
    """Two numbers of a thousand digits on each line, half after the point."""
    for _ in range(100):
        digits = [str(chance.randrange(10**999, 10**1000)) for _ in range(2)]
        print(*(f"{each[:500]}.{each[500:]}" for each in digits))


MAKERS = {"ledger": ledger, "convert": convert, "long-text": long_text}
case, *size = sys.argv[1:]
if size:
    print(*size)
else:
    MAKERS[case](random.Random(1))
