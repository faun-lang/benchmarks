"""Print an image of 640 by 480: `photo`, `screenshot` or `chart`, as its
samples, or with `png` as a file."""

import math
import random
import struct
import sys
import zlib

WIDTH, HEIGHT = 640, 480
chance = random.Random(8)


def photo():
    """Soft shapes with a little noise, in red, green and blue."""
    out = bytearray()
    for y in range(HEIGHT):
        for x in range(WIDTH):
            light = math.sin(x / 90) * math.cos(y / 70) * 60 + y / 6
            for shift in (110, 90, 60):
                tint = math.sin((x + y) / 200 + shift) * 20
                out.append(
                    min(255, max(0, int(light + tint + shift + chance.gauss(0, 2))))
                )
    return out


def screenshot():
    """Lines of text on panels, one with a gradient, in red, green, blue and
    alpha."""
    glyphs = [
        [chance.choice([0, 0, 0, 90, 200, 255]) for _ in range(96)] for _ in range(40)
    ]
    text = [
        [chance.randrange(60) for _ in range(WIDTH // 8)] for _ in range(HEIGHT // 16)
    ]
    out = bytearray()
    for y in range(HEIGHT):
        for x in range(WIDTH):
            paper = (36, 41, 47) if x < 160 else (250, 251, 252)
            if y < 48:
                paper = (30 + x // 8, 90 + y, 200 - x // 16)
            glyph = text[y // 16][x // 8]
            inked = glyph < 40 and 2 <= y % 16 < 14
            ink = glyphs[glyph][(y % 16 - 2) * 8 + x % 8] if inked else 0
            out += bytes((level * (255 - ink) + 120 * ink) // 255 for level in paper)
            out.append(255)
    return out


def chart():
    """Bars of 12 colors, as positions in a palette."""
    heights = [chance.randrange(HEIGHT) for _ in range(WIDTH // 20)]
    return bytearray(
        x // 20 % 11 + 1 if x % 20 < 16 and HEIGHT - y < heights[x // 20] else 0
        for y in range(HEIGHT)
        for x in range(WIDTH)
    )


def paeth(a, b, c):
    p = a + b - c
    distances = [(abs(p - a), 0, a), (abs(p - b), 1, b), (abs(p - c), 2, c)]
    return min(distances)[2]


def filtered(pixels, size):
    """Each row with the filter that leaves the smallest signed differences."""
    out = bytearray()
    stride = WIDTH * size
    above = bytes(stride)
    for start in range(0, len(pixels), stride):
        row = pixels[start : start + stride]
        near = list(zip(row, bytes(size) + row, above, bytes(size) + above))
        rows = [
            row,
            bytes((x - a) & 255 for x, a, _, _ in near),
            bytes((x - b) & 255 for x, _, b, _ in near),
            bytes((x - (a + b) // 2) & 255 for x, a, b, _ in near),
            bytes((x - paeth(a, b, c)) & 255 for x, a, b, c in near),
        ]
        sums = [sum(min(x, 256 - x) for x in each) for each in rows]
        best = sums.index(min(sums))
        out.append(best)
        out += rows[best]
        above = bytes(row)
    return out


def chunk(kind, data):
    body = kind + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))


def png(name, pixels):
    code, size = {"photo": (2, 3), "screenshot": (6, 4), "chart": (3, 1)}[name]
    header = struct.pack(">IIBBBBB", WIDTH, HEIGHT, 8, code, 0, 0, 0)
    out = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
    if name == "chart":
        colors = bytes([255] * 3 + [chance.randrange(256) for _ in range(33)])
        out += chunk(b"PLTE", colors)
        rows = b"".join(
            b"\0" + pixels[at : at + WIDTH] for at in range(0, len(pixels), WIDTH)
        )
    else:
        rows = filtered(pixels, size)
    return out + chunk(b"IDAT", zlib.compress(bytes(rows))) + chunk(b"IEND", b"")


if __name__ == "__main__":
    name = sys.argv[1]
    pixels = {"photo": photo, "screenshot": screenshot, "chart": chart}[name]()
    sys.stdout.buffer.write(png(name, pixels) if "png" in sys.argv[2:] else pixels)
