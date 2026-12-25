"""Print an input: trips with plain fields, with quoted ones, or many plain ones.

    inputs.py plain|quoted|large"""

import csv
import random
import sys

chance = random.Random(7)
quoted = sys.argv[1] == "quoted"
words = ["north", "harbour", "late", "Zoë", "return", "x"]
writer = csv.writer(sys.stdout, lineterminator="\n")
writer.writerow(["id", "city", "note", "distance", "riders"])
for index in range({"plain": 10_000, "quoted": 10_000, "large": 600_000}[sys.argv[1]]):
    note = " ".join(chance.choices(words, k=4))
    if quoted:
        note = f'{note}, "{chance.choice(words)}"\n{note}'
    city = chance.choice(["Leeds", "Oslo", "Kraków", "Rio, RJ" if quoted else "Rio"])
    distance = round(chance.uniform(0, 90), 2)
    writer.writerow([index, city, note, distance, chance.choice(["", "1", "2", "14"])])
