"""The inputs programs read, made the same every time from a seed. Each
function writes one at a size to a file."""

import json
import random
import string


def words(size, output):
    """A text of `size` words, a few of them very frequent and most rare, as
    in a language, with capitals and punctuation."""
    chance = random.Random(1)
    vocabulary = [
        "".join(
            chance.choices(string.ascii_lowercase + "éèüñøç", k=chance.randint(2, 11))
        )
        for _ in range(50_000)
    ]
    for _ in range(0, size, 10):
        # Raising a uniform number to a power crowds the choices at the front.
        line = [
            vocabulary[int(len(vocabulary) * chance.random() ** 4)] for _ in range(10)
        ]
        line[0] = line[0].capitalize()
        line[chance.randrange(9)] += ","
        output.write((" ".join(line) + ".\n").encode())


def access(size, output):
    """`size` lines of a web server's log, one in a hundred of them damaged."""
    chance = random.Random(2)
    sections = [
        "news",
        "about",
        "blog",
        "docs",
        "products",
        "search",
        "static",
        "users",
    ]
    paths = [f"/{chance.choice(sections)}/{number}" for number in range(5000)]
    for number in range(size):
        address = f"203.0.113.{chance.randrange(256)}"
        time = f"{number // 3600 % 24:02}:{number // 60 % 60:02}:{number % 60:02}"
        # Raising a uniform number to a power crowds the choices at the front.
        path = paths[int(len(paths) * chance.random() ** 3)]
        status = chance.choices([200, 304, 404, 500], [90, 6, 3, 1])[0]
        sent = "-" if status == 304 else chance.randint(200, 50_000)
        line = f'{address} - - [06/Dec/2026:{time} +0000] "GET {path} HTTP/1.1" {status} {sent}'
        if chance.random() < 0.01:
            damaged = [line.replace('"', "", 1), line.rpartition(" ")[0], address]
            line = chance.choice([*damaged, line.replace("GET ", "", 1)])
        output.write((line + "\n").encode())


def numbers(size, output):
    """`size` whole numbers below a billion, a line each."""
    chance = random.Random(4)
    for _ in range(size):
        output.write(b"%d\n" % chance.randrange(1_000_000_000))


def shapes(size, output):
    """`size` lines describing shapes, one in a hundred of them badly."""
    chance = random.Random(5)
    for _ in range(size):
        a, b = chance.randint(1, 1000), chance.randint(1, 1000)
        good = [f"square {a}", f"rectangle {a} {b}", f"triangle {a} {b}"]
        bad = [f"rectangle {a}", f"circle {a}", "square big", f"square {a} {b}"]
        lines = bad if chance.random() < 0.01 else good
        output.write((chance.choice(lines) + "\n").encode())


def runs(size, output):
    """`size` lines of runs of letters, most of them short."""
    chance = random.Random(6)
    for _ in range(size):
        letters = chance.choices("abcd", k=20)
        line = "".join(letter * int(1 / (chance.random() + 0.02)) for letter in letters)
        output.write((line + "\n").encode())


def sums(size, output):
    """`size` lines to work out, most with a name or two given a value first,
    and one in a hundred of them wrong."""
    chance = random.Random(7)

    def written(depth, names):
        if depth == 0 or chance.random() < 0.2:
            return chance.choice([str(chance.randint(0, 99)), *names])
        left, right = written(depth - 1, names), written(depth - 1, names)
        operator = chance.choice("+-*")
        # Products are kept to small numbers, so that none overflows.
        if operator == "*":
            return f"{chance.randint(2, 9)} * ({right})"
        return chance.choice(["{} {} {}", "({} {} {})"]).format(left, operator, right)

    for _ in range(size):
        names = chance.choice([[], ["x"], ["x", "total"]])
        lets = [
            f"let {name} = {written(1, names[:at])}; " for at, name in enumerate(names)
        ]
        line = "".join(lets) + written(4, names)
        if chance.random() < 0.01:
            line += chance.choice([" +", ")", " 7", " * * 2", " + unknown", "; 1"])
        output.write((line + "\n").encode())


def orders(size, output):
    """`size` orders of an item, a quantity and a price, one in twenty wrong."""
    chance = random.Random(8)
    for _ in range(size):
        item = chance.choice(["apple", "banana", "cherry"])
        quantity, price = chance.randint(1, 50), chance.randint(10, 999)
        order = f"{item} {quantity} {price}"
        if chance.random() < 0.05:
            order = chance.choice(
                [
                    f"durian {quantity} {price}",
                    f"{item} some {price}",
                    f"{item} {quantity} 3.50",
                    f"{item} {quantity + 100} {price}",
                    f"{item} {quantity}",
                ]
            )
        output.write((order + "\n").encode())


def tickets(size, output):
    """`size` things done to support tickets, a quarter as many."""
    chance = random.Random(10)
    people = ["ada", "alan", "barbara", "edsger", "grace", "katherine"]
    for _ in range(size):
        ticket = f"T{chance.randrange(size // 4)}"
        assign = f"assign {ticket} {chance.choice(people)}"
        line = assign if chance.random() < 0.6 else f"close {ticket}"
        output.write((line + "\n").encode())


def purchases(size, output):
    """`size` purchases, each a customer, an item and a price in cents."""
    chance = random.Random(11)

    def names(count, shortest, longest):
        letters = string.ascii_lowercase
        lengths = [chance.randint(shortest, longest) for _ in range(count)]
        return ["".join(chance.choices(letters, k=length)) for length in lengths]

    customers, items = names(2000, 5, 9), names(500, 3, 14)
    for _ in range(size):
        customer, item = chance.choice(customers), chance.choice(items)
        output.write(f"{customer} {item} {chance.randint(99, 9999)}\n".encode())


def puzzles(size, output):
    """`size` Sudoku puzzles, all the same one rearranged: its digits renamed,
    and rows and columns moved within their bands."""
    chance = random.Random(13)
    puzzle = (
        "003020600900305001001806400008102900700000008"
        "006708200002609500800203009005010300"
    )

    def moved():
        bands = chance.sample(range(3), 3)
        return [
            3 * band + line for band in bands for line in chance.sample(range(3), 3)
        ]

    for _ in range(size):
        renamed = str.maketrans("123456789", "".join(chance.sample("123456789", 9)))
        rows, columns = moved(), moved()
        cells = (puzzle[9 * row + column] for row in rows for column in columns)
        output.write(("".join(cells).translate(renamed) + "\n").encode())


def pairs(size, output):
    """`size` pairs of words, the second the first misspelt."""
    chance = random.Random(14)
    letters = string.ascii_lowercase
    for _ in range(size):
        word = chance.choices(letters, k=chance.randint(4, 24))
        other = list(word)
        for _ in range(chance.randint(0, 5)):
            at = chance.randrange(len(other))
            added = chance.choice(
                ["", chance.choice(letters), chance.choice(letters) * 2]
            )
            other[at : at + 1] = added or other[at + 1 : at + 2]
            other = other or ["a"]
        output.write(f"{''.join(word)} {''.join(other)}\n".encode())


def maze(size, output):
    """A maze `size` places wide and tall, its edges all wall."""
    chance = random.Random(15)
    edge = b"#" * size + b"\n"
    output.write(edge)
    for row in range(1, size - 1):
        places = chance.choices("#.", [30, 70], k=size - 2)
        # The two ends are clear, with room enough not to be walled in.
        room = min(10, size // 5)
        if row <= room:
            places[:room] = "." * room
        if row >= size - 1 - room:
            places[-room:] = "." * room
        output.write(f"#{''.join(places)}#\n".encode())
    output.write(edge)


def data(size, output):
    """`size` random bytes, for the digests."""
    output.write(random.Random(f"data:{size}").randbytes(size))


def users(size, output):
    """A JSON array of `size` user records: integers, floats with two
    decimals, strings with escapes and text beyond ASCII, booleans, null, and
    objects and arrays inside them."""
    cities = ["Zürich", "Montréal", "Kyōto", "São Paulo", "Oslo", "Lagos"]
    tags = ["alpha", "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta"]
    chance = random.Random(size)

    def user(index):
        return {
            "id": index,
            "name": f"user{index}",
            "email": f"user{index}@example.com",
            "active": chance.random() < 0.5,
            "score": round(chance.randint(0, 999) + chance.randint(1, 99) / 100, 2),
            "tags": chance.sample(tags, chance.randint(0, 4)),
            "address": {
                "city": chance.choice(cities),
                "zip": f"{chance.randint(0, 99999):05d}",
            },
            "friends": [chance.randint(0, 10**12) for _ in range(chance.randint(0, 5))],
            "note": None if chance.random() < 0.7 else f'said "hi"\tat {index}\n',
        }

    text = json.dumps(
        [user(index) for index in range(size)],
        ensure_ascii=False,
        separators=(",", ":"),
    )
    output.write(text.encode())


def readings(size, output):
    """A CSV of `size` weather readings under a header: a station, an hour,
    then the temperature, humidity, pressure and wind, one in a hundred of
    them left empty."""
    chance = random.Random(10)
    stations = [
        "".join(chance.choices(string.ascii_lowercase, k=chance.randint(4, 9)))
        for _ in range(200)
    ]
    output.write(b"station,hour,temperature,humidity,pressure,wind\n")
    for hour in range(size):
        measures = [
            f"{chance.gauss(11, 9):.1f}",
            f"{chance.random():.2f}",
            f"{chance.gauss(1013, 11):.1f}",
            f"{abs(chance.gauss(0, 6)):.2f}",
        ]
        measures = ["" if chance.random() < 0.01 else m for m in measures]
        row = [chance.choice(stations), str(hour), *measures]
        output.write((",".join(row) + "\n").encode())


def links(size, output):
    """`size` addresses of a site in no order, each with the address it
    redirects to, or `-` where it is a page. A few lead to one that is not
    there, and none leads back to itself."""
    chance = random.Random(16)
    sections = ["blog", "docs/guides", "docs/reference", "news", "products"]
    names = [
        "".join(chance.choices(string.ascii_lowercase, k=chance.randint(3, 9)))
        for _ in range(500)
    ]

    def address(number):
        section, year = chance.choice(sections), chance.randint(2010, 2026)
        title = "-".join(chance.choices(names, k=chance.randint(2, 5)))
        return f"https://www.example.com/{section}/{year}/{title}-{number}"

    addresses, lines = [], []
    for number in range(size):
        target = chance.choice(addresses) if addresses else "-"
        if chance.random() < 0.02:
            target = address(size + number)
        elif chance.random() < 0.12:
            target = "-"
        addresses.append(address(number))
        lines.append(f"{addresses[-1]} {target}\n")
    chance.shuffle(lines)
    output.write("".join(lines).encode())


GENERATORS = {
    "data": data,
    "users": users,
    "words": words,
    "access": access,
    "numbers": numbers,
    "shapes": shapes,
    "runs": runs,
    "sums": sums,
    "orders": orders,
    "tickets": tickets,
    "purchases": purchases,
    "puzzles": puzzles,
    "pairs": pairs,
    "maze": maze,
    "readings": readings,
    "links": links,
}
