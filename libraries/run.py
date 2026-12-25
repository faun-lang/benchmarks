#!/usr/bin/env python3
"""Compare a Faun library with the Rust crate people use for the same work.

    run.py [NAME...] [--library CHECKOUT] [--check]

A name is a library, a folder here, or one of its cases, as `json` or
`json/numbers`. README.md says what is measured."""

import argparse
import os
import subprocess
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT.parent))

from bench import BUILD, LANGUAGES, measured  # noqa: E402

SAMPLES = 5
SIDES = "faun", "rust"


def faun_program(folder, spec, checkout, build):
    """Build main.fn, against the library in `checkout` if one is given."""
    source = folder / "main.fn"
    if checkout:
        text = source.read_text()
        if spec["library"] not in text:
            raise SystemExit(f"{source} does not import {spec['library']}")
        source = build / "main.fn"
        moved = os.path.relpath(checkout.resolve(), build.resolve())
        source.write_text(text.replace(spec["library"], moved))
    output = build / "faun"
    command = ["faun", "build", source, "-o", output]
    subprocess.run(command, stdout=subprocess.DEVNULL, check=True)
    return output


def rust_program(folder, build):
    """Build the Cargo package, for the processor every program here is, and
    optimize it with its crates as one program that ends on a panic, as Faun
    does its libraries."""
    flags = [part for part in LANGUAGES["rust"]["build"] if part.startswith("-Ctarget")]
    settings = {
        "RUSTFLAGS": " ".join(flags),
        "CARGO_PROFILE_RELEASE_LTO": "fat",
        "CARGO_PROFILE_RELEASE_CODEGEN_UNITS": "1",
        "CARGO_PROFILE_RELEASE_PANIC": "abort",
    }
    subprocess.run(
        ["cargo", "build", "--release", "--locked", "--quiet", "--target-dir", build],
        cwd=folder,
        env=os.environ | settings,
        check=True,
    )
    package = tomllib.loads((folder / "Cargo.toml").read_text())["package"]["name"]
    return build / "release" / package


def input_of(folder, name, case, build):
    """The file a case reads: one of the folder's own, or what a command run
    there prints."""
    if "input" in case:
        return folder / case["input"]
    path = build / f"{name}.input"
    with open(path, "wb") as output:
        subprocess.run(case["generate"], cwd=folder, stdout=output, check=True)
    return path


def printed(command, stdin):
    with open(stdin, "rb") as source:
        done = subprocess.run(command, stdin=source, capture_output=True)
    if done.returncode:
        raise SystemExit(
            f"{command} left with {done.returncode}:\n{done.stderr.decode()}"
        )
    return done.stdout


def best(command, stdin):
    """The least of each figure over the samples: noise only ever adds."""
    samples = [measured(command, stdin=stdin) for _ in range(SAMPLES)]
    figures = {}
    for metric in "cpu_ns", "instructions", "rss_bytes":
        counted = [sample[metric] for sample in samples if sample[metric] is not None]
        figures[metric] = min(counted, default=None)
    return figures


def cell(figures, metric, scale):
    values = [figures[side][metric] for side in SIDES]
    if None in values:
        return f"{'-':>10}{'-':>10}{'-':>8}"
    faun, rust = values
    return f"{faun / scale:>10.1f}{rust / scale:>10.1f}{faun / rust:>7.2f}x"


def compare(library, names, checkout, only_check):
    folder = ROOT / library
    spec = tomllib.loads((folder / "cases.toml").read_text())
    build = BUILD / "libraries" / library
    build.mkdir(parents=True, exist_ok=True)
    programs = {
        "faun": faun_program(folder, spec, checkout, build),
        "rust": rust_program(folder, build),
    }
    for name, case in spec["cases"].items():
        if names and name not in names:
            continue
        stdin = input_of(folder, name, case, build)
        commands = {side: [programs[side], name, "1"] for side in SIDES}
        outputs = {side: printed(commands[side], stdin) for side in SIDES}
        if outputs["faun"] != outputs["rust"]:
            raise SystemExit(f"{library}/{name} differs: {outputs}")
        label = f"{library}/{name}"
        if only_check:
            print(f"{label:<24} agrees")
            continue
        figures = {
            side: best([programs[side], name, str(case["rounds"])], stdin)
            for side in SIDES
        }
        print(
            f"{label:<24}"
            + cell(figures, "cpu_ns", 1e6)
            + cell(figures, "instructions", 1e6)
            + cell(figures, "rss_bytes", 2**20),
            flush=True,
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("names", nargs="*", metavar="NAME")
    parser.add_argument("--library", type=Path, metavar="CHECKOUT")
    parser.add_argument(
        "--check", action="store_true", help="only compare what they print"
    )
    options = parser.parse_args()
    every = sorted(path.parent.name for path in ROOT.glob("*/cases.toml"))
    wanted = {}
    for name in options.names or every:
        library, _, case = name.partition("/")
        if library not in every:
            raise SystemExit(f"no library {library}: there are {', '.join(every)}")
        wanted.setdefault(library, []).append(case)
    if options.library and len(wanted) != 1:
        raise SystemExit("--library is a checkout of one library, so name that one")
    if not options.check:
        print(
            f"{'':<24}{'CPU, ms':^28}{'million instructions':^28}{'peak memory, MB':^28}"
        )
        print(f"{'':<24}" + f"{'Faun':>10}{'Rust':>10}{'ratio':>8}" * 3)
    for library, cases in wanted.items():
        compare(library, [] if "" in cases else cases, options.library, options.check)


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as failed:
        # The command has said why.
        raise SystemExit(failed.returncode)
