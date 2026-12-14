#!/usr/bin/env python3
"""Count what one Faun compiler does, to see how it changes over time.

    history.py              count the Faun in this shell
    history.py known HASH   exit with 0 if that commit has been counted

Each compiler builds every program of the suites marked `history` and runs it at its `quick` size under
Valgrind, which counts the same instructions on any machine however busy it is.
So this can run in CI, where a time would mean nothing. Memory does depend on the
kind of machine, which is kept with it. METHODOLOGY.md says what
is counted."""

import hashlib
import inspect
import json
import os
import platform
import re
import shutil
import statistics
import subprocess
import sys
import tempfile
from pathlib import Path

from bench import (
    BUILD,
    LANGUAGES,
    LIBRARY,
    PROGRAMS,
    ROOT,
    SUITES,
    folder_of,
    invocation,
    measured,
    suite_of,
)
from inputs import GENERATORS

HISTORY = ROOT / "history"
FAUN = LANGUAGES["faun"]
TIMEOUT = 1800

# What is counted of each program. Less of each is better.
MEASURES = (
    "instructions",
    "memory",
    "binary",
    "compile_instructions",
    "compile_memory",
)


def counted(command, cwd, stdin=None):
    """How many instructions a command runs in user space."""
    valgrind = ["valgrind", "--tool=cachegrind", "--cache-sim=no"]
    with open(stdin or os.devnull, "rb") as source:
        done = subprocess.run(
            [*valgrind, "--cachegrind-out-file=/dev/null", *map(str, command)],
            cwd=cwd,
            stdin=source,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            text=True,
            timeout=TIMEOUT,
        )
    found = re.search(r"I +refs: +([\d,]+)", done.stderr)
    if done.returncode or not found:
        raise RuntimeError(f"{command[0]} failed:\n{done.stderr[-2000:]}")
    return int(found[1].replace(",", ""))


def memory(command, cwd, stdin=None):
    """The median peak of a few runs: the kernel's count is off by a little."""
    peaks = [measured(command, cwd=cwd, stdin=stdin)["rss_bytes"] for _ in range(5)]
    return statistics.median(peaks)


def fingerprint(program):
    """What a program's counts depend on besides the compiler. Counts can be
    compared only where this is the same."""
    spec = PROGRAMS[program]
    kind = spec.get("input")
    maker = None
    if kind == "fasta":
        maker = (ROOT / "tools/fasta.c").read_text()
    elif kind:
        maker = inspect.getsource(GENERATORS[kind])
    read = [FAUN["source"], *([spec["file"]] if "file" in spec else [])]
    parts = [
        FAUN["build"],
        [(folder_of(program) / name).read_text() for name in read],
        spec.get("quick", spec.get("args")),
        maker,
    ]
    return hashlib.sha256(json.dumps(parts).encode()).hexdigest()[:16]


def count(program):
    """What one program takes to build and to run."""
    output = BUILD / "bin" / program / "faun"
    output.parent.mkdir(parents=True, exist_ok=True)
    output.unlink(missing_ok=True)
    with tempfile.TemporaryDirectory(prefix="history-") as directory:
        # The repo's layout, so a program finds the shared library.
        folder = Path(directory) / folder_of(program).relative_to(ROOT)
        shutil.copytree(folder_of(program), folder)
        shutil.copytree(LIBRARY, Path(directory) / LIBRARY.name)
        build = [part.replace("{output}", str(output)) for part in FAUN["build"]]
        # An absolute path, since Valgrind runs a program and not a name.
        build[0] = shutil.which(build[0]) or build[0]
        compile_memory = memory(build, folder)
        compile_instructions = counted(build, folder)
    command, stdin = invocation(program, "faun", "check")
    with open(stdin or os.devnull, "rb") as source:
        done = subprocess.run(command, cwd=BUILD, stdin=source, capture_output=True)
    if (
        done.returncode
        or done.stdout != (folder_of(program) / "expected.out").read_bytes()
    ):
        raise RuntimeError("printed the wrong answer")
    command, stdin = invocation(program, "faun", "quick")
    return {
        "fingerprint": fingerprint(program),
        "instructions": counted(command, BUILD, stdin),
        "memory": memory(command, BUILD, stdin),
        "binary": output.stat().st_size,
        "compile_instructions": compile_instructions,
        "compile_memory": compile_memory,
    }


def machine():
    """The kind of machine this is, as far as it bears on memory: how the kernel
    counts it, and how many threads the compiler has."""
    try:
        system = platform.freedesktop_os_release()
    except OSError:
        system = {"ID": "linux"}
    kernel = ".".join(platform.release().split(".")[:2])
    name = " ".join([system["ID"], system.get("VERSION_ID", "")]).strip()
    return f"{name}, Linux {kernel}, {os.cpu_count()} threads"


def reason(problem):
    """The first thing a compiler said was wrong, or else the problem's own last
    line. What comes before has this machine's paths in it."""
    said = re.search(r"^error: .*", problem, re.M)
    return said[0] if said else problem.strip().splitlines()[-1]


def record():
    """Count every program with the Faun in this shell, and keep the counts.
    One that this Faun can't build or gets wrong is left out, with why."""
    commit, date = os.environ["FAUN_COMMIT"], os.environ["FAUN_DATE"]
    programs, failed = {}, {}
    for program, spec in PROGRAMS.items():
        if not SUITES[suite_of(program)].get("history"):
            continue
        # One with no size does so little that the machine shows in its counts.
        if "quick" not in spec:
            continue
        try:
            programs[program] = count(program)
            print(f"counted {program}", file=sys.stderr, flush=True)
        except (RuntimeError, SystemExit, subprocess.TimeoutExpired) as problem:
            failed[program] = reason(str(problem))
            print(f"FAILED {program}: {failed[program]}", file=sys.stderr, flush=True)
    if not programs:
        raise SystemExit("this Faun builds none of the programs")
    # The compiler's commit date, so that old ones can be counted later.
    when = (
        f"{date[:4]}-{date[4:6]}-{date[6:8]}T{date[8:10]}:{date[10:12]}:{date[12:14]}Z"
    )
    entry = {
        "commit": commit,
        "date": when,
        "machine": machine(),
        "programs": programs,
        "failed": failed,
    }
    HISTORY.mkdir(exist_ok=True)
    path = HISTORY / f"{when[:10]}-{commit[:7]}.json"
    path.write_text(json.dumps(entry, indent=2) + "\n")
    print(path.relative_to(ROOT))


def entries():
    """Every compiler counted, the oldest first."""
    found = [json.loads(path.read_text()) for path in HISTORY.glob("*.json")]
    return sorted(found, key=lambda entry: entry["date"])


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "known":
        known = any(entry["commit"].startswith(sys.argv[2]) for entry in entries())
        raise SystemExit(0 if known else 1)
    if len(sys.argv) > 1:
        raise SystemExit(__doc__)
    record()


if __name__ == "__main__":
    main()
