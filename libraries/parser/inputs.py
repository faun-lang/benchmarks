"""Print one of the inputs, the same every time."""

import json
import random
import sys


def calculator(chance):
    """Lines of arithmetic, each with two names given a value first, and one in
    a hundred of them wrong."""

    def written(depth, names):
        if depth == 0 or chance.random() < 0.2:
            return chance.choice([str(chance.randint(0, 99)), *names])
        # Products are kept to small numbers, so that none overflows.
        if chance.random() < 0.3:
            return f"{chance.randint(2, 9)} * ({written(depth - 1, names)})"
        left, right = written(depth - 1, names), written(depth - 1, names)
        shape = chance.choice(["{} {} {}", "({} {} {})"])
        return shape.format(left, chance.choice("+-"), right)

    for _ in range(2000):
        line = f"let x = {written(1, [])}; let total = {written(1, ['x'])}; "
        line += written(4, ["x", "total"])
        if chance.random() < 0.01:
            line += chance.choice([" +", ")", " 7", " * * 2", " + unknown"])
        yield line


def document(chance):
    """Records of the same members."""
    names = ["Ada Lovelace", "Zoë", 'Grace "Amazing" Hopper']
    yield json.dumps(
        [
            {
                "id": index,
                "name": chance.choice(names),
                "score": round(chance.uniform(-1000, 1000), 3),
                "active": chance.random() < 0.5,
                "manager": None,
                "tags": chance.sample(["red", "green", "blue", "line\nbreak"], 2),
            }
            for index in range(2000)
        ],
        ensure_ascii=False,
        indent=1,
    )


MAKERS = {"calculator": calculator, "json": document}
for line in MAKERS[sys.argv[1]](random.Random(7)):
    print(line)
