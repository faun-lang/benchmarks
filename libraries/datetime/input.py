"""Print 2,000 lines of random dates from 2000 to 2029: `utc`, `log`, `local`,
`seconds` or `days`."""

import datetime
import random
import sys

FORMATS = {
    "utc": "%Y-%m-%dT%H:%M:%SZ",
    "log": "%d/%b/%Y:%H:%M:%S",
    "local": "%Y-%m-%dT%H:%M:%S",
    "days": "%Y-%m-%d",
}

chance = random.Random(11)
start = datetime.datetime(2000, 1, 1)
for _ in range(2000):
    seconds = chance.randrange(30 * 365 * 86400)
    if sys.argv[1] == "seconds":
        print(946_684_800 + seconds)
        continue
    date = start + datetime.timedelta(seconds=seconds)
    line = date.strftime(FORMATS[sys.argv[1]])
    if sys.argv[1] == "log":
        line += chance.choice([" +0000", " -0700", " +0530"])
    print(line)
