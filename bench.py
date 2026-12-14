#!/usr/bin/env python3
"""Compare languages: what each compiler takes to build a program, and what
the program built takes to run.

    bench.py check             build every program and check what it prints
    bench.py run               measure, and write the results as JSON
    bench.py report [RESULTS]  the results as Markdown, by default the newest
    bench.py compare           what changed in Faun's programs in the newest run

`--only` picks a program as `suite/program`, a suite, or a playlist.
README.md says what is measured and how."""

import argparse
import datetime
import fcntl
import functools
import gzip
import hashlib
import inspect
import json
import math
import os
import platform
import re
import shutil
import statistics
import subprocess
import sys
import tempfile
import time
import tomllib
from pathlib import Path

from inputs import GENERATORS
from quiet import Guard, last_core

ROOT = Path(__file__).resolve().parent
# BENCH_BUILD lets bench.py run from a read-only checkout, such as a flake
# input, which Faun's history does.
BUILD = Path(os.environ.get("BENCH_BUILD", ROOT / "build"))
RESULTS = ROOT / "results"
LANGUAGES = tomllib.loads((ROOT / "languages.toml").read_text())["languages"]
# A folder for each source of programs, and in it one for each program.
SUITES = dict(
    sorted(
        (
            (path.parent.name, tomllib.loads(path.read_text()))
            for path in (ROOT / "suites").glob("*/suite.toml")
        ),
        key=lambda item: item[1]["order"],
    )
)
# Every program by its `suite/program`, in the suites' order.
PROGRAMS = {
    f"{suite}/{name}": spec
    for suite, config in SUITES.items()
    for name, spec in config["programs"].items()
}
PLAYLISTS = tomllib.loads((ROOT / "playlists.toml").read_text())["playlists"]
# Faun code shared by programs, which each uses by a relative path.
LIBRARY = ROOT / "lib"
# What makes the `fasta` input: the benchmarks game's fasta, in C.
FASTA = ROOT / "suites/benchmarks-game/fasta/main.c"
TIMEOUT = 600

# Go's standard library is compiled once into this cache, as Rust's and C's
# come compiled. `build` keeps the program itself from being found in it.
ENVIRONMENT = os.environ | {
    "GOCACHE": str(BUILD / "go-cache"),
    "GOTOOLCHAIN": "local",
    "GOTELEMETRY": "off",
    "CGO_ENABLED": "0",
}


def build_tool(source, name):
    output = BUILD / name
    if not output.exists() or output.stat().st_mtime < source.stat().st_mtime:
        BUILD.mkdir(exist_ok=True)
        subprocess.run(["cc", "-O2", source, "-o", output], check=True)
    return output


IN_A_CGROUP = ["systemd-run", "--user", "--scope", "-q", "--"]


@functools.cache
def can_make_cgroups():
    """Whether systemd runs a command in a cgroup of its own here. It can be
    installed and yet have no session to ask, as on a CI machine."""
    if not shutil.which(IN_A_CGROUP[0]):
        return False
    return subprocess.run([*IN_A_CGROUP, "true"], capture_output=True).returncode == 0


def measured(command, cwd=None, stdin=None, alone=False):
    """What `command` took, as tools/measure.c says. `alone` runs it in a
    cgroup of its own, so `cgroup_bytes` is its whole process tree's peak."""
    with tempfile.TemporaryDirectory() as directory:
        result = Path(directory) / "result.json"
        wrapped = [build_tool(ROOT / "tools/measure.c", "measure"), result, *command]
        if alone and can_make_cgroups():
            wrapped = [*IN_A_CGROUP, *wrapped]
        else:
            alone = False
        with open(stdin or os.devnull, "rb") as source:
            done = subprocess.run(
                wrapped,
                cwd=cwd,
                env=ENVIRONMENT,
                stdin=source,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.PIPE,
                timeout=TIMEOUT,
            )
        if done.returncode:
            raise SystemExit(f"{command} failed:\n{done.stderr.decode()}")
        taken = json.loads(result.read_text())
    if not alone:
        taken["cgroup_bytes"] = None
    return taken


def folder_of(program):
    return ROOT / "suites" / program


def suite_of(program):
    return program.partition("/")[0]


def written_in(program, languages):
    """Those of `languages` a program is written in: its suite's, in the
    suite's order, that its folder has a source for."""
    return [
        language
        for language in SUITES[suite_of(program)]["languages"]
        if language in languages
        and (folder_of(program) / LANGUAGES[language]["source"]).exists()
    ]


def members(playlist):
    """The programs of a playlist, in the suites' order: those it names, and
    those with any of its tags."""
    named, tags = set(playlist.get("programs", [])), set(playlist.get("tags", []))
    return [
        program
        for program, spec in PROGRAMS.items()
        if program in named or tags & set(spec.get("tags", []))
    ]


def chosen(only):
    """The programs `--only` names: each of its parts, apart by commas, a
    suite, a playlist, `suite/program`, or a program's name in one suite."""
    found = []
    for part in filter(None, only.split(",")):
        if part in SUITES:
            found += [program for program in PROGRAMS if suite_of(program) == part]
        elif part in PLAYLISTS:
            found += members(PLAYLISTS[part])
        elif part in PROGRAMS:
            found.append(part)
        else:
            named = [program for program in PROGRAMS if program.endswith(f"/{part}")]
            if len(named) != 1:
                raise SystemExit(
                    f"{part} is "
                    + (f"in several suites: {', '.join(named)}" if named else "unknown")
                )
            found += named
    return list(dict.fromkeys(found)) if only else list(PROGRAMS)


def sized(language):
    """Whether a language builds a program for one size, which is then the
    size it must be run at."""
    return any("{size}" in part for part in LANGUAGES[language]["build"])


def build_command(program, language):
    """How a program is built in a language, before `{output}` and `{size}`
    are filled in: Cargo where its folder has a manifest, and any libraries
    its suite.toml links."""
    spec = LANGUAGES[language]
    manifest = folder_of(program) / "Cargo.toml"
    command = spec["cargo"] if "cargo" in spec and manifest.exists() else spec["build"]
    return command + PROGRAMS[program].get("link", {}).get(language, [])


def build(program, language, nonce, which="check"):
    """Build a program from scratch, returning what that took. The source is
    copied to a new folder and ends in a comment of its own, so no compiler's
    cache can answer for it."""
    spec = LANGUAGES[language]
    output = binary(program, language)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.unlink(missing_ok=True)
    with tempfile.TemporaryDirectory(prefix="bench-") as directory:
        # The repo's layout is kept, so a program finds the shared library by
        # its path from the program's folder.
        folder = Path(directory) / folder_of(program).relative_to(ROOT)
        shutil.copytree(folder_of(program), folder)
        shutil.copytree(LIBRARY, Path(directory) / LIBRARY.name)
        with open(folder / spec["source"], "a") as source:
            source.write(f"{spec['comment']} build {os.getpid()} {nonce}\n")
        size = str(PROGRAMS[program].get(which, ""))
        command = [
            part.replace("{output}", str(output)).replace("{size}", size)
            for part in build_command(program, language)
        ]
        return measured(command, cwd=folder, alone=True)


def binary(program, language):
    return BUILD / "bin" / program / language


def invocation(program, language, which):
    """The command that runs a program at its `which` size, and its input."""
    spec = PROGRAMS[program]
    command = [str(binary(program, language))]
    if which not in spec:
        return [*command, *spec.get("args", [])], None
    size = str(spec[which])
    if "file" in spec:
        return [*command, size], folder_of(program) / spec["file"]
    if "input" in spec:
        path = made_input(spec["input"], int(size))
        return ([*command, path.name], None) if spec.get("by_name") else (command, path)
    return [*command, size], None


def made_input(kind, size):
    """The file programs read, made once and kept."""
    path = BUILD / f"{kind}-{size}.txt"
    maker = FASTA if kind == "fasta" else ROOT / "inputs.py"
    if not path.exists() or path.stat().st_mtime < maker.stat().st_mtime:
        partial = path.with_suffix(".partial")
        with open(partial, "wb") as output:
            if kind == "fasta":
                tool = build_tool(FASTA, "fasta")
                subprocess.run([tool, str(size)], stdout=output, check=True)
            else:
                GENERATORS[kind](size, output)
        partial.rename(path)
    return path


def printed(program, language, which):
    command, stdin = invocation(program, language, which)
    with open(stdin or os.devnull, "rb") as source:
        done = subprocess.run(
            command, cwd=BUILD, stdin=source, capture_output=True, timeout=TIMEOUT
        )
    if done.returncode:
        raise SystemExit(
            f"{program} in {language} left with {done.returncode}:\n"
            + done.stderr.decode()
        )
    return done.stdout


def check(program, languages):
    """Build a program's programs and hold each to the committed output."""
    expected = (folder_of(program) / "expected.out").read_bytes()
    for language in languages:
        build(program, language, "check")
        if printed(program, language, "check") != expected:
            raise SystemExit(f"{program} in {language} printed the wrong answer")
        if PROGRAMS[program].get("by_name"):
            check_missing_file(program, language)
        print(f"ok  {program:32} {LANGUAGES[language]['name']}", file=sys.stderr)


def check_missing_file(program, language):
    """A program that opens a file says so where there is none, and fails."""
    command = [binary(program, language), "missing.txt"]
    done = subprocess.run(command, cwd=BUILD, capture_output=True, text=True)
    if (done.returncode, done.stdout, done.stderr) != (
        1,
        "",
        "can't open missing.txt\n",
    ):
        raise SystemExit(f"{program} in {language} mishandled a missing file: {done}")


def uncommented(source, comment):
    """`source` without its comments."""
    if comment == "//":
        # Strings and characters are matched first, so a comment's mark in one
        # is kept.
        tokens = r'"(?:\\.|[^"\\])*"|`[^`]*`|\'(?:\\.|[^\'\\])\'|//[^\n]*|/\*.*?\*/'
        source = re.sub(
            tokens,
            lambda match: " " if match[0].startswith("/") else match[0],
            source,
            flags=re.S,
        )
    else:
        source = without_faun_comments(source)
    return source


def stripped(source, comment):
    """`source` without its comments, each run of white space one space."""
    return re.sub(r"\s+", " ", uncommented(source, comment)).strip()


def without_faun_comments(source):
    # A string's `${...}` holds code, which may hold strings and braces.
    kept, contexts, at = [], ["code"], 0
    while at < len(source):
        char = source[at]
        step = 1
        if contexts[-1] in ("'", '"'):
            if char == "\\":
                step = 2
            elif contexts[-1] == '"' and source.startswith("${", at):
                contexts.append("braces")
                step = 2
            elif char == contexts[-1]:
                contexts.pop()
        elif char == "#":
            end = source.find("\n", at)
            at = len(source) if end < 0 else end
            continue
        elif char in ("'", '"'):
            contexts.append(char)
        elif char == "{":
            contexts.append("braces")
        elif char == "}" and len(contexts) > 1:
            contexts.pop()
        kept.append(source[at : at + step])
        at += step
    return "".join(kept)


def source_bytes(program, language):
    spec = LANGUAGES[language]
    source = (folder_of(program) / spec["source"]).read_text()
    # Level 1, as the benchmarks game compresses them.
    return len(gzip.compress(stripped(source, spec["comment"]).encode(), 1, mtime=0))


def lines_of_code(source, comment):
    """How many lines of `source` hold something besides comments."""
    return sum(1 for line in uncommented(source, comment).splitlines() if line.strip())


def source_lines(program, language):
    spec = LANGUAGES[language]
    source = (folder_of(program) / spec["source"]).read_text()
    return lines_of_code(source, spec["comment"])


def first_line(path):
    try:
        return Path(path).read_text().splitlines()[0]
    except (OSError, IndexError):
        return None


def machine():
    """The computer, as the results describe it."""
    cpuinfo = Path("/proc/cpuinfo").read_text()
    cpu = re.search(r"model name\s*: (.*)", cpuinfo)
    if not cpu and shutil.which("lscpu"):
        # Arm's /proc/cpuinfo names no model, but lscpu knows its cores'.
        listed = subprocess.run(["lscpu"], capture_output=True, text=True).stdout
        cpu = re.search(r"Model name:\s*(.*)", listed)
    cores = set(re.findall(r"physical id\s*: (\d+).*?core id\s*: (\d+)", cpuinfo, re.S))
    memory = re.search(r"MemTotal:\s*(\d+)", Path("/proc/meminfo").read_text())
    cpus = "/sys/devices/system/cpu"
    # A core's clock and the cache it shares both bear on the times.
    boost = first_line(f"{cpus}/cpufreq/boost")
    try:
        system = platform.freedesktop_os_release()["PRETTY_NAME"]
    except OSError:
        system = "Linux"
    return {
        "cpu": cpu[1] if cpu else "unknown",
        "cores": len(cores) or None,
        "threads": os.cpu_count(),
        "l2": first_line(f"{cpus}/cpu0/cache/index2/size"),
        "l3": first_line(f"{cpus}/cpu0/cache/index3/size"),
        "memory_gib": round(int(memory[1]) / 2**20) if memory else None,
        "system": system,
        "kernel": platform.release(),
        "governor": first_line(f"{cpus}/cpu0/cpufreq/scaling_governor"),
        "boost": None if boost is None else boost == "1",
    }


def versions(languages):
    found = {}
    for language in languages:
        done = subprocess.run(
            LANGUAGES[language]["version"], capture_output=True, text=True, check=True
        )
        found[language] = done.stdout.splitlines()[0]
    if "faun" in found:
        found["faun"] += f" ({os.environ.get('FAUN_REVISION', 'unknown')})"
    return found


def fingerprint(program, language, which, cpu):
    """What a sample depends on: samples with one fingerprint can be mixed,
    whenever they were taken."""
    spec = LANGUAGES[language]
    # Its own source and what that includes, not the other languages'.
    others = {other["source"] for other in LANGUAGES.values()} - {spec["source"]}
    folder = sorted(folder_of(program).iterdir())
    files = [
        file for file in folder if file.suffix != ".md" and file.name not in others
    ]
    files += [ROOT / "quiet.py", ROOT / "tools/measure.c"]
    # A program that uses the shared library depends on it too.
    source = folder_of(program) / spec["source"]
    if source.exists() and f"/{LIBRARY.name}/" in source.read_text():
        files += sorted(LIBRARY.rglob("*.fn"))
    kind = PROGRAMS[program].get("input")
    made_by = None
    if kind == "fasta":
        files.append(FASTA)
    elif kind:
        made_by = inspect.getsource(GENERATORS[kind])
    parts = [
        machine(),
        cpu,
        build_command(program, language),
        # A path in the Nix store names the exact compiler.
        os.path.realpath(shutil.which(spec["build"][0]) or ""),
        PROGRAMS[program].get(which, PROGRAMS[program].get("args")),
        [(file.name, file.read_text()) for file in files],
        made_by,
    ]
    return hashlib.sha256(json.dumps(parts).encode()).hexdigest()


def published(folder=RESULTS):
    """Every run published in `folder`, the oldest first."""
    found = [json.loads(path.read_text()) for path in folder.glob("*.json")]
    return sorted(found, key=lambda results: results["date"])


def computer(results):
    """Which kind of machine a run was on. Runs before `arch` was kept were
    all on x86-64."""
    return results["machine"].get("cpu"), results.get("arch", "x86_64")


def latest(runs):
    """The newest of each program's measures in `runs`, each from the newest
    run to have it, with that run's date and Faun. A run may measure only a
    suite or a program, so the newest alone may not have them all. Only runs
    on the newest run's kind of machine are taken, since times from two
    machines can't be set side by side."""
    if not runs:
        return None
    newest = runs[-1]
    merged = newest | {"versions": {}, "programs": []}
    seen = set()
    for results in reversed(runs):
        if computer(results) != computer(newest):
            continue
        found = {entry["program"] for entry in results["programs"]} - seen
        merged["programs"] += [
            entry | {"date": results["date"], "faun": results["versions"].get("faun")}
            for entry in results["programs"]
            if entry["program"] in found
        ]
        for language, version in results["versions"].items():
            merged["versions"].setdefault(language, version)
        merged["guarded"] = merged["guarded"] and results["guarded"]
        seen |= found
    return merged


class Progress:
    """The samples taken so far, kept in a file so that a run which stopped
    can be taken up again. With no file, nothing is kept."""

    def __init__(self, path):
        self.path = path
        self.samples = {}
        if path and path.exists():
            self.samples = json.loads(path.read_text())

    def take_published(self, folder):
        """Use the samples published in `folder` too, the newest first, so
        that a run measures only what changed since."""
        for results in reversed(published(folder)):
            for entry in results["programs"]:
                kinds = {kind: entry[kind] for kind in ("compile", "run")}
                self.samples.setdefault(entry["fingerprint"], kinds)

    def of(self, key, kind):
        return self.samples.setdefault(key, {}).setdefault(kind, [])

    def add(self, key, kind, sample):
        self.of(key, kind).append(sample)
        if self.path:
            # Renamed into place, so stopping midway leaves the last one whole.
            partial = self.path.with_suffix(".partial")
            partial.write_text(json.dumps(self.samples))
            partial.rename(self.path)


def run(args, programs, languages, progress):
    which = "quick" if args.quick else "full"
    results = {
        "date": datetime.datetime.now(datetime.UTC).isoformat(timespec="seconds"),
        "machine": machine(),
        "versions": versions(
            [
                language
                for language in languages
                if any(written_in(program, [language]) for program in programs)
            ]
        ),
        "arch": platform.machine(),
        "sizes": which,
        "cpu": args.cpu,
        "guarded": not args.noisy,
        "programs": [],
    }
    guard = Guard(None if args.noisy else args.wait * 3600)
    everywhere = os.sched_getaffinity(0)
    asked = languages
    for program in programs:
        languages = written_in(program, asked)
        # Its builds also warm the compilers' caches and Go's library.
        check(program, languages)
        for language in filter(sized, languages):
            build(program, language, "sized", which)
        keys = {
            language: fingerprint(program, language, which, args.cpu)
            for language in languages
        }

        def lacking(kind, wanted):
            """The languages in turn, until each has the samples wanted."""
            for trial in range(wanted):
                for language in languages:
                    if len(progress.of(keys[language], kind)) <= trial:
                        yield language

        # At the measured size there is no committed output: the languages
        # must agree.
        answers = {printed(program, language, which) for language in languages}
        if len(answers) != 1:
            raise SystemExit(f"{program}: the languages disagree at the {which} size")
        for i, language in enumerate(lacking("compile", args.compiles)):
            if i == 0:
                guard.wait()
            progress.add(
                keys[language],
                "compile",
                guard.sample(lambda: build(program, language, time.time_ns(), which)),
            )
        # Programs run on one CPU; compilers, as in use, on them all.
        os.sched_setaffinity(0, {args.cpu})
        for i, language in enumerate(lacking("run", args.runs)):
            if i == 0:
                guard.wait(args.cpu)
            command, stdin = invocation(program, language, which)
            progress.add(
                keys[language],
                "run",
                guard.sample(
                    lambda: measured(command, cwd=BUILD, stdin=stdin), args.cpu
                ),
            )
        os.sched_setaffinity(0, everywhere)
        for language in languages:
            results["programs"].append(
                {
                    "program": program,
                    "language": language,
                    "fingerprint": keys[language],
                    "size": PROGRAMS[program].get(which),
                    "source_bytes": source_bytes(program, language),
                    "source_lines": source_lines(program, language),
                    "binary_bytes": binary(program, language).stat().st_size,
                    "compile": progress.of(keys[language], "compile"),
                    "run": progress.of(keys[language], "run"),
                }
            )
        print(
            f"measured {program}; disturbed samples taken again: {guard.discarded}",
            file=sys.stderr,
            flush=True,
        )
    return results


def middle(samples, metric):
    values = [sample[metric] for sample in samples if sample[metric] is not None]
    return statistics.median(values) if values else None


# What each kind of measure can be written in, smallest first.
TIME = [("µs", 1e3), ("ms", 1e6), ("s", 1e9)]
SIZE = [("B", 1), ("kB", 1e3), ("MB", 1e6)]
COUNT = [("", 1), ("k", 1e3), ("M", 1e6), ("G", 1e9)]
# A ratio is written to a hundredth whatever it is beside.
RATIO = [("", 1.0)]


class Column:
    """How to write values that will be compared: all in one unit, the largest
    that still shows the least of them, and to as many decimals."""

    def __init__(self, units, values):
        known = [value for value in values if value is not None] or [0]
        least, most = min(known), max(known)
        self.unit, self.scale = units[0]
        for unit, scale in units:
            if least >= 0.2 * scale:
                self.unit, self.scale = unit, scale
        small, large = least < 10 * self.scale, most >= 100 * self.scale
        self.decimals = 2 - large - (not small)
        if units is RATIO:
            self.decimals = 2
        elif self.scale == 1:
            self.decimals = 0

    def headed(self, label):
        return f"{label} ({self.unit})" if self.unit else label

    def write(self, value):
        return "-" if value is None else f"{value / self.scale:,.{self.decimals}f}"


def columns(rows, kinds):
    """A table's heading and rows, each `(label, units)` of `kinds` a column."""
    found = [
        Column(units, [row[i] for _, row in rows]) for i, (_, units) in enumerate(kinds)
    ]
    header = [column.headed(label) for column, (label, _) in zip(found, kinds)]
    return ["", *header], [
        [name, *(column.write(value) for column, value in zip(found, row))]
        for name, row in rows
    ]


def table(header, rows):
    widths = [max(len(row[i]) for row in [header, *rows]) for i in range(len(header))]
    lines = [header, ["-" * width for width in widths], *rows]
    return "\n".join(
        "| " + " | ".join(cell.ljust(width) for cell, width in zip(line, widths)) + " |"
        for line in lines
    )


def geometric(values):
    values = list(values)
    return math.prod(values) ** (1 / len(values)) if values else None


def mean_of_means(groups):
    """The geometric mean of each group's geometric mean, so that a group of
    many counts for no more than a group of few."""
    return geometric(geometric(group) for group in groups if group)


def does_work(program):
    """Whether a program has a size to work at. One without says nothing of how
    a language runs a program, so the means leave it out."""
    return "full" in PROGRAMS[program]


def suite_mean(ratios):
    """The mean of a suite's programs' ratios, `{program: ratio}`: the mean
    of its topics' means where it has topics, so that a topic of many
    programs counts for no more than one of few."""
    groups = {}
    for program, ratio in ratios.items():
        if does_work(program):
            groups.setdefault(PROGRAMS[program].get("topic"), []).append(ratio)
    return mean_of_means(groups.values())


# The measures the tables across programs and suites compare.
ACROSS = (
    ("Time", "wall_ns"),
    ("Instructions", "instructions"),
    ("Memory", "rss_bytes"),
)


def to_best(by_program, metric):
    """Each language's figure as a multiple of the best language's on each
    program, as the site gives them: `{language: {program: ratio}}`."""
    found = {}
    for program, entries in by_program.items():
        medians = {
            language: middle(entry["run"], metric)
            for language, entry in entries.items()
        }
        medians = {language: value for language, value in medians.items() if value}
        if not medians:
            continue
        best = min(medians.values())
        for language, value in medians.items():
            found.setdefault(language, {})[program] = value / best
    return {language: found[language] for language in LANGUAGES if language in found}


def ratio_table(rows, languages):
    """Rows of `(label, {language: ratio})` as a table of multiples."""
    header = ["", *(LANGUAGES[language]["name"] for language in languages)]
    return table(
        header,
        [
            [
                label,
                *(
                    "-" if (ratio := found.get(language)) is None else f"{ratio:.2f}"
                    for language in languages
                ),
            ]
            for label, found in rows
        ],
    )


def across(by_program):
    """Each measure in a table: each language's figure as a multiple of the
    best's, a row a program, and the suite's mean."""
    out = []
    for label, metric in ACROSS:
        ratios = to_best(by_program, metric)
        rows = [
            (
                program.partition("/")[2],
                {
                    language: found[program]
                    for language, found in ratios.items()
                    if program in found
                },
            )
            for program in by_program
        ]
        means = {language: suite_mean(found) for language, found in ratios.items()}
        out += [f"{label}:", ratio_table([*rows, ("mean", means)], list(ratios))]
    return out


def across_suites(by_program):
    """Each measure in a table: each language's figure as a multiple of the
    best's, a row a suite, and the mean of the suites' means."""
    out = [
        "## Across suites",
        "Each language's time, instructions and peak memory as a multiple of the "
        "best language's on each program, so 1.00 is the best. A suite's row is the "
        "geometric mean of its programs, and the last row the mean of the suites' "
        "means, so that a large suite counts for no more than a small one. "
        "`C+` and `Rust+` are `expert.c` and `expert.rs`.",
    ]
    for label, metric in ACROSS:
        ratios = to_best(by_program, metric)
        rows = []
        for suite, config in SUITES.items():
            means = {
                language: mean
                for language, found in ratios.items()
                if (
                    mean := suite_mean(
                        {p: r for p, r in found.items() if suite_of(p) == suite}
                    )
                )
            }
            if means:
                rows.append((config["name"], means))
        overall = {
            language: mean_of_means(
                [[found[language]] for _, found in rows if language in found]
            )
            for language in ratios
        }
        out += [f"{label}:", ratio_table([*rows, ("mean", overall)], list(ratios))]
    return out


def compare(before, after, language="faun"):
    """One language's instructions, time and memory in two results, a row for
    each program both measured at one size, as Markdown."""

    def entries(results):
        return {
            entry["program"]: entry
            for entry in results["programs"]
            if entry["language"] == language
        }

    old, new = entries(before), entries(after)
    kinds = [
        (label, units)
        for metric, units in (("Instr.", COUNT), ("Time", TIME), ("RSS", SIZE))
        for label in (metric, "now", "×")
    ]
    kinds = [(label, RATIO if label == "×" else units) for label, units in kinds]
    rows = []
    for program in old:
        if program not in new or old[program]["size"] != new[program]["size"]:
            continue
        row = []
        for metric in ("instructions", "wall_ns", "rss_bytes"):
            was = middle(old[program]["run"], metric)
            now = middle(new[program]["run"], metric)
            row += [was, now, now / was]
        rows.append((program, row))
    versions = (before["versions"][language], after["versions"][language])
    return f"{versions[0]} and then {versions[1]}:\n\n" + table(*columns(rows, kinds))


def report(results):
    by_program = {}
    for entry in results["programs"]:
        # Results can be older than the last program taken out.
        if entry["program"] in PROGRAMS:
            by_program.setdefault(entry["program"], {})[entry["language"]] = entry
    # In the programs' order, and each program's languages in its suite's.
    by_program = {
        program: {
            language: by_program[program][language]
            for language in SUITES[suite_of(program)]["languages"]
            if language in by_program[program]
        }
        for program in PROGRAMS
        if program in by_program
    }
    machine = results["machine"]
    out = [
        "# Results",
        f"{results['date'][:10]}, {machine['cpu']}, Linux {machine['kernel']}, "
        f"{results['sizes']} sizes. [README.md](README.md) says what is measured. "
        "Each figure is the median of its samples. `Times` is the time as a multiple "
        "of the fastest, `RSS` the peak memory, `Lines` the source's lines that are "
        "neither blank nor only comment, and `Gzip` the source compressed.",
    ]
    if not results["guarded"]:
        others = statistics.mean(
            sample["others"]
            for entry in results["programs"]
            for sample in entry["compile"] + entry["run"]
        )
        out.append(
            "**Measured without waiting for a quiet machine:** other work kept "
            f"{others:.1f} threads busy on average, so the times are rough."
        )
    # Two ways of writing a program in one language share its compiler.
    out.append(
        "\n".join(
            f"- {version}" for version in dict.fromkeys(results["versions"].values())
        )
    )
    out += across_suites(by_program)
    for suite, config in SUITES.items():
        mine = {
            program: entries
            for program, entries in by_program.items()
            if suite_of(program) == suite
        }
        if not mine:
            continue
        runs = sorted(
            {
                f"{entry['date'][:10]} with {entry['faun']}"
                for entries in mine.values()
                for entry in entries.values()
                if entry.get("faun")
            }
        )
        out += [
            f"## {config['name']}",
            f"[{config['name']}](suites/{suite}), as its README says."
            + (f" Measured {' and '.join(runs)}." if runs else "")
            + " Each language's figures as a multiple of the best's on each program:",
            *across(mine),
        ]
        for program, entries in mine.items():
            out += program_tables(program, entries)
    return "\n\n".join(out) + "\n"


def program_tables(program, entries):
    """What each language's program took to run and to build."""
    fastest = min(middle(entry["run"], "wall_ns") for entry in entries.values())
    rows, compiles = [], []
    for language, entry in entries.items():
        name = LANGUAGES[language]["name"]
        ran, compiled = entry["run"], entry["compile"]
        wall = middle(ran, "wall_ns")
        ran_in = [
            wall,
            wall / fastest,
            middle(ran, "instructions"),
            middle(ran, "rss_bytes"),
            entry.get("source_lines"),
            entry["source_bytes"],
        ]
        rows.append((name, ran_in))
        measures = ("wall_ns", "cpu_ns", "instructions", "cgroup_bytes")
        built = [middle(compiled, measure) for measure in measures]
        compiles.append((name, [*built, entry["binary_bytes"]]))
    measured_at = next(iter(entries.values()))["size"]
    return [
        f"### {program}" + (f", {measured_at:,}" if measured_at else ""),
        "Running, and the source:",
        table(
            *columns(
                rows,
                [
                    ("Time", TIME),
                    ("Times", RATIO),
                    ("Instr.", COUNT),
                    ("RSS", SIZE),
                    ("Lines", COUNT[:1]),
                    ("Gzip", SIZE[:1]),
                ],
            )
        ),
        "Compiling, and the binary:",
        table(
            *columns(
                compiles,
                [
                    ("Time", TIME),
                    ("CPU", TIME),
                    ("Instr.", COUNT),
                    ("Memory", SIZE),
                    ("Binary", SIZE),
                ],
            )
        ),
    ]


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    commands = parser.add_subparsers(dest="command", required=True)
    checking = commands.add_parser("check")
    running = commands.add_parser("run")
    for command in (checking, running):
        command.add_argument(
            "--only",
            default="",
            help="a program as suite/program, a suite or a playlist; several apart by commas",
        )
        command.add_argument(
            "--languages", default=",".join(LANGUAGES), help="comma separated"
        )
    running.add_argument("--quick", action="store_true", help="the small sizes")
    running.add_argument("--runs", type=int, default=5)
    running.add_argument("--compiles", type=int, default=5)
    running.add_argument(
        "--cpu",
        type=int,
        default=last_core(),
        help="the CPU programs run on, by default the last core's",
    )
    running.add_argument(
        "--wait", type=float, default=12, help="hours to wait for a quiet machine"
    )
    running.add_argument(
        "--noisy", action="store_true", help="measure however busy the machine is"
    )
    running.add_argument(
        "--restart", action="store_true", help="measure everything anew"
    )
    running.add_argument("-o", "--output", type=Path, required=True)
    commands.add_parser("report").add_argument(
        "results", type=Path, nargs="*", help="by default the newest of results/"
    )
    comparing = commands.add_parser("compare")
    comparing.add_argument("results", type=Path, nargs="*", help="an older and a newer")
    args = parser.parse_args()

    if args.command == "report":
        runs = [json.loads(path.read_text()) for path in args.results]
        found = latest(sorted(runs, key=lambda results: results["date"]) or published())
        if not found:
            parser.error("there are no results to report")
        sys.stdout.write(report(found))
        return
    if args.command == "compare":
        # The newest run, against the newest of each program before it.
        runs = [json.loads(path.read_text()) for path in args.results] or published()
        if len(runs) < 2:
            parser.error("there are not two results to compare")
        print(compare(latest(runs[:-1]), runs[-1]))
        return
    programs = chosen(args.only)
    languages = args.languages.split(",")
    if not set(languages) <= set(LANGUAGES):
        parser.error("no such language")
    # Two at once would share build/, and disturb each other.
    BUILD.mkdir(exist_ok=True)
    lock = open(BUILD / "lock", "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        raise SystemExit("another bench.py is using build/")
    if args.command == "check":
        for program in programs:
            check(program, written_in(program, languages))
        return
    if args.runs < 1 or args.compiles < 1:
        parser.error("measure at least once")
    path = None if args.noisy else args.output.with_suffix(".progress")
    if path and args.restart:
        path.unlink(missing_ok=True)
    progress = Progress(path)
    if path and not args.restart:
        progress.take_published(RESULTS)
    results = run(args, programs, languages, progress)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(results, indent=1) + "\n")
    if path:
        path.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
