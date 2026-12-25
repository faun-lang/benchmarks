"""Print a mebibyte of random bytes, the same every time."""

import random
import sys

sys.stdout.buffer.write(random.Random(1).randbytes(1 << 20))
