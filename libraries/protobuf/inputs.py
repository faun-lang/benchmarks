"""Print messages of `orders.proto`, each after its size, the same every time."""

import random
import struct
import sys

WORDS = "red green blue lamp chair table glass long small Zürich Oslo Rome north".split()


def varint(value):
    value &= 2**64 - 1
    encoded = bytearray()
    while value > 127:
        encoded.append(value & 127 | 128)
        value >>= 7
    return bytes([*encoded, value])


def zigzag(value):
    return varint(2 * value if value >= 0 else -2 * value - 1)


def number(field, encoded):
    return varint(field * 8) + encoded


def fixed(field, value, kind):
    return varint(field * 8 + 1) + struct.pack(kind, value)


def delimited(field, body):
    body = body.encode() if isinstance(body, str) else body
    return varint(field * 8 + 2) + varint(len(body)) + body


def text(chance, count):
    return " ".join(chance.choices(WORDS, k=count))


def item(chance):
    return (
        delimited(1, text(chance, 2))
        + number(2, varint(chance.randint(1, 300)))
        + number(3, zigzag(chance.randint(-500, 90_000)))
    )


def order(chance):
    address = b"".join(
        delimited(field, text(chance, words)) for field, words in [(1, 3), (2, 1), (3, 1)]
    )
    parts = [number(1, varint(chance.randrange(2**40))), delimited(2, text(chance, 2))]
    parts += [number(3, varint(chance.randint(1, 2)))]
    parts += [delimited(4, item(chance)) for _ in range(chance.randint(1, 7))]
    parts += [delimited(5, address)]
    if chance.random() < 0.3:
        parts += [delimited(6, text(chance, 8))]
    if chance.random() < 0.5:
        parts += [delimited(7, text(chance, 1))]
    else:
        parts += [fixed(8, chance.random() * 100, "<d")]
    for key in ["gift", "source"][: chance.randint(0, 2)]:
        parts += [delimited(9, delimited(1, key) + delimited(2, text(chance, 1)))]
    return b"".join([*parts, fixed(10, chance.randrange(2**60), "<Q")])


def series(chance):
    """A thousand readings, a second apart."""
    start = 1_700_000_000_000 + chance.randrange(10**9)
    return b"".join(
        [
            delimited(1, text(chance, 1)),
            delimited(2, b"".join(varint(start + 1000 * n) for n in range(1000))),
            delimited(3, b"".join(zigzag(chance.randint(-100, 100)) for _ in range(1000))),
            delimited(4, struct.pack("<1000d", *(chance.random() for _ in range(1000)))),
        ]
    )


MAKERS = {"orders": (order, 1000), "series": (series, 15)}
make, count = MAKERS[sys.argv[1]]
chance = random.Random(1)
for _ in range(count):
    message = make(chance)
    sys.stdout.buffer.write(varint(len(message)) + message)
