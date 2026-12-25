"""Print one of the inputs, the same every time."""

import json
import random
import sys


def numbers(chance):
    """Outlines of longitudes and latitudes, as a map of borders has.

    Half are rounded, and half have every digit a float needs."""
    return {
        "type": "MultiPolygon",
        "coordinates": [
            [
                [
                    round(chance.uniform(-180, 180), digits),
                    round(chance.uniform(-90, 90), digits),
                ]
                for _ in range(chance.randint(5, 200))
            ]
            for digits in [12, 17] * 50
        ],
    }


def text(chance):
    """Posts whose text has line breaks, quotes and letters beyond ASCII."""
    words = 'the of and to a in is "that" for it naïve café über 東京 日本語 привет 🎉 path\\to'.split()
    return [
        {
            "id": 505_874_900_000_000_000 + chance.randrange(10**12),
            "author": {
                "name": chance.choice(words[4:]),
                "verified": chance.random() < 0.1,
            },
            "text": " ".join(chance.choices(words, k=20)) + "\n" * chance.randint(0, 2),
            "reply_to": None,
        }
        for _ in range(1000)
    ]


def orders(chance):
    """Orders, each an object of the same members."""
    return [
        {
            "id": number,
            "customer": f"customer-{chance.randrange(1000)}",
            "paid": chance.random() < 0.8,
            "total": chance.randrange(100_000) / 100,
            "items": [
                {
                    "sku": f"sku-{chance.randrange(500)}",
                    "quantity": chance.randint(1, 9),
                }
                for _ in range(chance.randint(1, 5))
            ],
        }
        for number in range(1000)
    ]


MAKERS = {"numbers": numbers, "text": text, "orders": orders}
made = MAKERS[sys.argv[1]](random.Random(1))
# Some letters are escaped, as many writers do, and the rest are as they are.
if sys.argv[1] == "text":
    halves = [made[: len(made) // 2], made[len(made) // 2 :]]
    escaped, plain = (
        json.dumps(half, ensure_ascii=ascii)[1:-1]
        for half, ascii in zip(halves, [True, False])
    )
    print(f"[{escaped}, {plain}]")
else:
    print(json.dumps(made, separators=(",", ":")))
