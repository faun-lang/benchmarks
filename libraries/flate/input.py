"""Print an input: `log`, `words` or `pixels`, as it is, with `zlib` as a zlib
stream, or with `zip` as an archive."""

import io
import random
import sys
import zipfile
import zlib

sys.path.insert(0, "../..")

from inputs import GENERATORS  # noqa: E402


def generated(name, size):
    output = io.BytesIO()
    GENERATORS[name](size, output)
    return output.getvalue()


def pixels():
    """A gradient with noise, each byte less the one three before it, as PNG
    filters it."""
    chance = random.Random(6)
    steps = [0] * 40 + [1] * 12 + [255] * 8 + list(range(2, 12)) + list(range(245, 255))
    return bytes(chance.choices(steps, k=2_000_000))


INPUTS = {
    "log": lambda: generated("access", 30_000),
    "words": lambda: generated("words", 400_000),
    "pixels": pixels,
}


def archive(data):
    """The data in files of 20,000 bytes, after 100 bytes that are not part of
    the archive."""
    output = io.BytesIO()
    with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as target:
        for at in range(0, len(data), 20_000):
            target.writestr(
                zipfile.ZipInfo(f"logs/{at}.txt"),
                data[at : at + 20_000],
                zipfile.ZIP_DEFLATED,
            )
    return bytes(100) + output.getvalue()


if __name__ == "__main__":
    data = INPUTS[sys.argv[1]]()
    form = sys.argv[2] if len(sys.argv) > 2 else ""
    if form == "zlib":
        data = zlib.compress(data)
    if form == "zip":
        data = archive(data)
    sys.stdout.buffer.write(data)
