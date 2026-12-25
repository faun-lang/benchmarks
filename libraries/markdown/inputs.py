"""Print one of the inputs."""

import random
import sys
from pathlib import Path


def readmes():
    """What the programs here say about themselves."""
    folder = Path(__file__).resolve().parents[2] / "programs"
    return "\n".join(path.read_text() for path in sorted(folder.glob("*/README.md")))


def dense():
    """A document with markup in every line, the same every time."""
    chance = random.Random(1)
    words = "the of and to a in is it café über 東京 привет 🎉 AT&amp;T 2*3 snake_case"

    def phrase(least=3, most=12):
        return " ".join(chance.choices(words.split(), k=chance.randint(least, most)))

    def line():
        marked = [
            f"**{phrase(1, 4)}**",
            f"*{phrase(1, 4)}*",
            f"~~{phrase(1, 2)}~~",
            f"`{phrase(1, 3)}`",
            f"[{phrase(1, 3)}](https://example.org/{chance.randrange(1000)})",
            f"[{phrase(1, 3)}][guide]",
            f"***{phrase(1, 2)}** {phrase(1, 2)}*",
        ]
        return f"{phrase()} {chance.choice(marked)} {phrase()}"

    def block():
        cells = [f"| {phrase(1, 3)} | {line()} |" for _ in range(3)]
        return chance.choice(
            [
                f"{line()}\n{line()}\n{line()}",
                f"{line()}\n{line()}",
                f"## {line()}",
                f"> {line()}\n> {line()}",
                f"- {line()}\n- {line()}\n  - {line()}",
                f"1. {line()}\n2. {line()}",
                f"- [x] {line()}\n- [ ] {line()}",
                f"```rust\nlet x = &{chance.randrange(100)} < y;\n```",
                "\n".join(["| Name | Note |", "| :--- | ---: |", *cells]),
            ]
        )

    blocks = "\n\n".join(block() for _ in range(1000))
    return f"{blocks}\n\n[guide]: https://example.org/guide 'The guide'\n"


sys.stdout.reconfigure(encoding="utf-8")
print({"readmes": readmes, "dense": dense}[sys.argv[1]]())
