"""Print one of the inputs, the same every time."""

import random
import sys


def lock(chance):
    """A lock file, as Cargo writes them."""
    names = [f"{chance.choice(['serde', 'tokio', 'http'])}-{n}" for n in range(1000)]
    print("# This file is generated.\nversion = 4")
    for name in names:
        print(f'\n[[package]]\nname = "{name}"')
        print(f'version = "{chance.randrange(3)}.{chance.randrange(40)}.0"')
        print('source = "registry+https://github.com/rust-lang/crates.io-index"')
        print(f'checksum = "{chance.randbytes(32).hex()}"')
        if needs := sorted(chance.sample(names, chance.randrange(5))):
            print("dependencies = [")
            for need in needs:
                print(f' "{need}",')
            print("]")


def settings(chance):
    """The settings of a hundred services, as a person writes them."""
    print('title = "Services"\n')
    for number in range(100):
        print(f"# Service {number}, which must stay up.\n[services.service-{number}]")
        print(f'host = "10.0.{chance.randrange(256)}.{chance.randrange(256)}"')
        print(f"port = {chance.randrange(1024, 65536)}  # above the reserved ports")
        print(f"enabled = {chance.choice(['true', 'false'])}")
        print(f"weight = {chance.randrange(1, 1000) / 100}")
        print(f"tags = {chance.sample(['web', 'db', 'cache', 'beta'], 2)}")
        print(f"since = 20{chance.randrange(10, 27)}-03-{chance.randrange(10, 28)}T07:32:00Z")
        print(f"limits.memory = {chance.randrange(1, 64) * 1024}")
        print(f"limits.files = {chance.randrange(1, 64) * 100}\n")
        print(f"[services.service-{number}.owner]")
        print(f'name = "{chance.choice(["Ada", "Grace", "Zoë"])}"')
        print(f"contact = {{ team = 'team-{chance.randrange(20)}', pager = true }}\n")


{"lock": lock, "settings": settings}[sys.argv[1]](random.Random(1))
