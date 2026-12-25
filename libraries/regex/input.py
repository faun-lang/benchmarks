"""Print an input that the programs here read too: `words` or `access`."""

import sys

sys.path.insert(0, "../..")

from inputs import GENERATORS  # noqa: E402

SIZES = {"words": 400_000, "access": 30_000}

if __name__ == "__main__":
    name = sys.argv[1]
    GENERATORS[name](SIZES[name], sys.stdout.buffer)
