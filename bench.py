#!/usr/bin/env python3
"""Compare languages: what each compiler takes to build a program, and what
the program built takes to run.

    bench.py check           build every program and check what it prints
    bench.py run             measure, and write the results as JSON
    bench.py report RESULTS  the results as Markdown
    bench.py compare         what changed between the two newest collection results

`--benchmarks` measures the benchmark collection in place of the examples.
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
BUILD = ROOT / "build"
EXAMPLES = ROOT / "examples"
CONFIG = tomllib.loads((ROOT / "examples.toml").read_text())
LANGUAGES = CONFIG["languages"]
# The benchmark collection: programs measured as the examples are, which the
# site does not show. It has ways of writing a program besides the languages.
BENCHMARKS = ROOT / "benchmarks"
# Faun code shared by programs, which each uses by a relative path.
LIBRARY = ROOT / "lib"
COLLECTION = tomllib.loads((ROOT / "benchmarks.toml").read_text())
WRITTEN = LANGUAGES | COLLECTION["languages"]
PROGRAMS = CONFIG["examples"] | COLLECTION["benchmarks"]
TIMEOUT = 600

# Go's standard library is compiled once into this cache, as Rust's and C's
# come compiled. `build` keeps the program itself from being found in it.
ENVIRONMENT = os.environ | {
    "GOCACHE": str(BUILD / "go-cache"),
    "GOTOOLCHAIN": "local",
    "GOTELEMETRY": "off",
    "CGO_ENABLED": "0",
}


def build_tool(name):
    output = BUILD / name
    source = ROOT / "tools" / f"{name}.c"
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
        wrapped = [build_tool("measure"), result, *command]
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


def folder_of(example):
    return (BENCHMARKS if example in COLLECTION["benchmarks"] else EXAMPLES) / example


def written_in(example, languages):
    """Those of `languages` an example is written in. An example is in every
    language; a benchmark is in those its folder has a source for."""
    return [
        language
        for language in languages
        if (folder_of(example) / WRITTEN[language]["source"]).exists()
    ]


def sized(language):
    """Whether a language builds a program for one size, which is then the
    size it must be run at."""
    return any("{size}" in part for part in WRITTEN[language]["build"])


def build(example, language, nonce, which="check"):
    """Build a program from scratch, returning what that took. The source is
    copied to a new folder and ends in a comment of its own, so no compiler's
    cache can answer for it."""
    spec = WRITTEN[language]
    output = program(example, language)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.unlink(missing_ok=True)
    with tempfile.TemporaryDirectory(prefix="bench-") as directory:
        # The repo's layout is kept, so a program finds the shared library by
        # its path from the program's folder.
        folder = Path(directory) / folder_of(example).relative_to(ROOT)
        shutil.copytree(folder_of(example), folder)
        shutil.copytree(LIBRARY, Path(directory) / LIBRARY.name)
        with open(folder / spec["source"], "a") as source:
            source.write(f"{spec['comment']} build {os.getpid()} {nonce}\n")
        size = str(PROGRAMS[example].get(which, ""))
        command = [
            part.replace("{output}", str(output)).replace("{size}", size)
            for part in spec["build"]
        ]
        return measured(command, cwd=folder, alone=True)


def program(example, language):
    return BUILD / "bin" / example / language


def invocation(example, language, which):
    """The command that runs a program at its `which` size, and its input."""
    spec = PROGRAMS[example]
    command = [str(program(example, language))]
    if which not in spec:
        return [*command, *spec.get("args", [])], None
    size = str(spec[which])
    if "file" in spec:
        return [*command, size], folder_of(example) / spec["file"]
    if "input" in spec:
        path = made_input(spec["input"], int(size))
        return ([*command, path.name], None) if spec.get("by_name") else (command, path)
    return [*command, size], None


def made_input(kind, size):
    """The file programs read, made once and kept."""
    path = BUILD / f"{kind}-{size}.txt"
    maker = ROOT / ("tools/fasta.c" if kind == "fasta" else "inputs.py")
    if not path.exists() or path.stat().st_mtime < maker.stat().st_mtime:
        partial = path.with_suffix(".partial")
        with open(partial, "wb") as output:
            if kind == "fasta":
                tool = build_tool("fasta")
                subprocess.run([tool, str(size)], stdout=output, check=True)
            else:
                GENERATORS[kind](size, output)
        partial.rename(path)
    return path


def printed(example, language, which):
    command, stdin = invocation(example, language, which)
    with open(stdin or os.devnull, "rb") as source:
        done = subprocess.run(
            command, cwd=BUILD, stdin=source, capture_output=True, timeout=TIMEOUT
        )
    if done.returncode:
        raise SystemExit(
            f"{example} in {language} left with {done.returncode}:\n"
            + done.stderr.decode()
        )
    return done.stdout


def check(example, languages):
    """Build an example's programs and hold each to the committed output."""
    expected = (folder_of(example) / "expected.out").read_bytes()
    for language in languages:
        build(example, language, "check")
        if printed(example, language, "check") != expected:
            raise SystemExit(f"{example} in {language} printed the wrong answer")
        if PROGRAMS[example].get("by_name"):
            check_missing_file(example, language)
        print(f"ok  {example:14} {WRITTEN[language]['name']}", file=sys.stderr)


def check_missing_file(example, language):
    """A program that opens a file says so where there is none, and fails."""
    command = [program(example, language), "missing.txt"]
    done = subprocess.run(command, cwd=BUILD, capture_output=True, text=True)
    if (done.returncode, done.stdout, done.stderr) != (
        1,
        "",
        "can't open missing.txt\n",
    ):
        raise SystemExit(f"{example} in {language} mishandled a missing file: {done}")


def stripped(source, comment):
    """`source` without its comments, each run of white space one space."""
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
    return re.sub(r"\s+", " ", source).strip()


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


def source_bytes(example, language):
    spec = WRITTEN[language]
    source = (folder_of(example) / spec["source"]).read_text()
    # Level 1, as the benchmarks game compresses them.
    return len(gzip.compress(stripped(source, spec["comment"]).encode(), 1, mtime=0))


def first_line(path):
    try:
        return Path(path).read_text().splitlines()[0]
    except (OSError, IndexError):
        return None


def machine():
    """The computer, as the results describe it."""
    cpuinfo = Path("/proc/cpuinfo").read_text()
    cpu = re.search(r"model name\s*: (.*)", cpuinfo)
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
            WRITTEN[language]["version"], capture_output=True, text=True, check=True
        )
        found[language] = done.stdout.splitlines()[0]
    if "faun" in found:
        found["faun"] += f" ({os.environ.get('FAUN_REVISION', 'unknown')})"
    return found


def fingerprint(example, language, which, cpu):
    """What a sample depends on: samples with one fingerprint can be mixed,
    whenever they were taken."""
    spec = WRITTEN[language]
    # Its own source and what that includes, not the other languages'.
    others = {other["source"] for other in WRITTEN.values()} - {spec["source"]}
    folder = sorted(folder_of(example).iterdir())
    files = [
        file for file in folder if file.suffix != ".md" and file.name not in others
    ]
    files += [ROOT / "quiet.py", ROOT / "tools/measure.c"]
    # A program that uses the shared library depends on it too.
    source = folder_of(example) / spec["source"]
    if source.exists() and f"/{LIBRARY.name}/" in source.read_text():
        files += sorted(LIBRARY.rglob("*.fn"))
    kind = PROGRAMS[example].get("input")
    made_by = None
    if kind == "fasta":
        files.append(ROOT / "tools/fasta.c")
    elif kind:
        made_by = inspect.getsource(GENERATORS[kind])
    parts = [
        machine(),
        cpu,
        spec["build"],
        # A path in the Nix store names the exact compiler.
        os.path.realpath(shutil.which(spec["build"][0]) or ""),
        PROGRAMS[example].get(which, PROGRAMS[example].get("args")),
        [(file.name, file.read_text()) for file in files],
        made_by,
    ]
    return hashlib.sha256(json.dumps(parts).encode()).hexdigest()


def newest_results(folder=ROOT / "results"):
    """The results published last in `folder`, or None where there are none."""
    found = [json.loads(path.read_text()) for path in folder.glob("*.json")]
    return max(found, key=lambda results: results["date"], default=None)


class Progress:
    """The samples taken so far, kept in a file so that a run which stopped
    can be taken up again. With no file, nothing is kept."""

    def __init__(self, path):
        self.path = path
        self.samples = {}
        if path and path.exists():
            self.samples = json.loads(path.read_text())

    def take_published(self, folder):
        """Use the newest samples published in `folder` too, so that a run
        measures only what changed since."""
        published = newest_results(folder)
        for entry in published["programs"] if published else []:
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


def run(args, examples, languages, progress):
    which = "quick" if args.quick else "full"
    results = {
        "date": datetime.datetime.now(datetime.UTC).isoformat(timespec="seconds"),
        "machine": machine(),
        "versions": versions(
            [
                language
                for language in languages
                if any(written_in(example, [language]) for example in examples)
            ]
        ),
        "benchmarks": args.benchmarks,
        "sizes": which,
        "cpu": args.cpu,
        "guarded": not args.noisy,
        "programs": [],
    }
    guard = Guard(None if args.noisy else args.wait * 3600)
    everywhere = os.sched_getaffinity(0)
    chosen = languages
    for example in examples:
        languages = written_in(example, chosen)
        # Its builds also warm the compilers' caches and Go's library.
        check(example, languages)
        for language in filter(sized, languages):
            build(example, language, "sized", which)
        keys = {
            language: fingerprint(example, language, which, args.cpu)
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
        answers = {printed(example, language, which) for language in languages}
        if len(answers) != 1:
            raise SystemExit(f"{example}: the languages disagree at the {which} size")
        for i, language in enumerate(lacking("compile", args.compiles)):
            if i == 0:
                guard.wait()
            progress.add(
                keys[language],
                "compile",
                guard.sample(lambda: build(example, language, time.time_ns(), which)),
            )
        # Programs run on one CPU; compilers, as in use, on them all.
        os.sched_setaffinity(0, {args.cpu})
        for i, language in enumerate(lacking("run", args.runs)):
            if i == 0:
                guard.wait(args.cpu)
            command, stdin = invocation(example, language, which)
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
                    "example": example,
                    "language": language,
                    "fingerprint": keys[language],
                    "size": PROGRAMS[example].get(which),
                    "source_bytes": source_bytes(example, language),
                    "binary_bytes": program(example, language).stat().st_size,
                    "compile": progress.of(keys[language], "compile"),
                    "run": progress.of(keys[language], "run"),
                }
            )
        print(
            f"measured {example}; disturbed samples taken again: {guard.discarded}",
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


def across(by_example, order, subject="faun"):
    """Every benchmark in one table for time and one for memory: the
    subject's figure as a multiple of each other program's."""
    others = [
        language
        for language in order
        if language != subject
        and any(language in entries for entries in by_example.values())
    ]
    name = WRITTEN[subject]["name"]
    out = [
        "## Across all benchmarks",
        f"{name}'s time, instructions and peak memory as a multiple of each other "
        f"program's. Below 1.00 {name} is ahead. The last row is the geometric "
        "mean of those above it.",
        "\n".join(
            f"- `{WRITTEN[other]['name']}` is `{WRITTEN[other]['source']}`"
            for other in others
            if other in COLLECTION["languages"]
        ),
    ]
    for label, metric in (
        ("Time:", "wall_ns"),
        ("Instructions:", "instructions"),
        ("Memory:", "rss_bytes"),
    ):
        rows, columns = [], {other: [] for other in others}
        for example, entries in by_example.items():
            if subject not in entries:
                continue
            row = [example]
            for other in others:
                if other in entries:
                    ratio = middle(entries[subject]["run"], metric) / middle(
                        entries[other]["run"], metric
                    )
                    columns[other].append(ratio)
                    row.append(f"{ratio:.2f}")
                else:
                    row.append("-")
            rows.append(row)
        means = [
            f"{math.prod(ratios) ** (1 / len(ratios)):.2f}" if ratios else "-"
            for ratios in columns.values()
        ]
        header = ["", *(WRITTEN[other]["name"] for other in others)]
        out += [label, table(header, [*rows, ["mean", *means]])]
    return out


def compare(before, after, language="faun"):
    """One language's instructions, time and memory in two results, a row for
    each program both measured at one size, as Markdown."""

    def entries(results):
        return {
            entry["example"]: entry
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
    for example in old:
        if example not in new or old[example]["size"] != new[example]["size"]:
            continue
        row = []
        for metric in ("instructions", "wall_ns", "rss_bytes"):
            was = middle(old[example]["run"], metric)
            now = middle(new[example]["run"], metric)
            row += [was, now, now / was]
        rows.append((example, row))
    versions = (before["versions"][language], after["versions"][language])
    return f"{versions[0]} and then {versions[1]}:\n\n" + table(*columns(rows, kinds))


def report(results):
    by_example = {}
    for entry in results["programs"]:
        # Results can be older than the last example taken out.
        if entry["example"] not in PROGRAMS:
            continue
        by_example.setdefault(entry["example"], {})[entry["language"]] = entry
    machine = results["machine"]
    out = [
        "# Benchmarks" if results.get("benchmarks") else "# Results",
        f"{results['date'][:10]}, {machine['cpu']}, Linux {machine['kernel']}, "
        f"{results['sizes']} sizes. [README.md](README.md) says what is measured. "
        "Each figure is the median of its samples. `Times` is the time as a multiple "
        "of the fastest, `RSS` the peak memory, and `Gzip` the source compressed.",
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
    if results.get("benchmarks"):
        order = COLLECTION["order"]
        by_example = {
            example: dict(
                sorted(entries.items(), key=lambda item: order.index(item[0]))
            )
            for example, entries in by_example.items()
        }
        out += across(by_example, order)
    ratios = {}
    for example, entries in by_example.items():
        fastest = min(middle(entry["run"], "wall_ns") for entry in entries.values())
        rows, compiles = [], []
        for language, entry in entries.items():
            name = WRITTEN[language]["name"]
            ran, compiled = entry["run"], entry["compile"]
            wall = middle(ran, "wall_ns")
            ratio = wall / fastest
            if entry["size"] is not None:
                ratios.setdefault(name, []).append(ratio)
            ran_in = [
                wall,
                ratio,
                middle(ran, "instructions"),
                middle(ran, "rss_bytes"),
                entry["binary_bytes"],
                entry["source_bytes"],
            ]
            rows.append((name, ran_in))
            measures = ("wall_ns", "cpu_ns", "instructions", "cgroup_bytes")
            compiles.append((name, [middle(compiled, measure) for measure in measures]))
        measured_at = next(iter(entries.values()))["size"]
        out += [
            f"## {example}" + (f", {measured_at:,}" if measured_at else ""),
            "Running:",
            table(
                *columns(
                    rows,
                    [
                        ("Time", TIME),
                        ("Times", RATIO),
                        ("Instr.", COUNT),
                        ("RSS", SIZE),
                        ("Binary", SIZE),
                        ("Gzip", SIZE[:1]),
                    ],
                )
            ),
            "Compiling:",
            table(
                *columns(
                    compiles,
                    [
                        ("Time", TIME),
                        ("CPU time", TIME),
                        ("Instructions", COUNT),
                        ("Memory", SIZE),
                    ],
                )
            ),
        ]
    if ratios and not results.get("benchmarks"):
        means = ", ".join(
            f"{name} {math.prod(values) ** (1 / len(values)):.2f}"
            for name, values in ratios.items()
        )
        out.append(
            f"Geometric mean of running time as a multiple of the fastest, the greeting aside: {means}. "
            f"It is over {len(next(iter(ratios.values())))} programs, and says less "
            "than any one of them."
        )
    return "\n\n".join(out) + "\n"


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    commands = parser.add_subparsers(dest="command", required=True)
    checking = commands.add_parser("check")
    running = commands.add_parser("run")
    for command in (checking, running):
        command.add_argument(
            "--only", default="", help="examples whose names hold this"
        )
        command.add_argument(
            "--languages", default=",".join(WRITTEN), help="comma separated"
        )
    running.add_argument(
        "--benchmarks",
        action="store_true",
        help="the benchmark collection, not the examples",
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
    commands.add_parser("report").add_argument("results", type=Path)
    comparing = commands.add_parser("compare")
    comparing.add_argument("results", type=Path, nargs="*", help="an older and a newer")
    args = parser.parse_args()

    if args.command == "report":
        sys.stdout.write(report(json.loads(args.results.read_text())))
        return
    if args.command == "compare":
        found = [json.loads(path.read_text()) for path in args.results] or sorted(
            (
                json.loads(path.read_text())
                for path in (BENCHMARKS / "results").glob("*.json")
            ),
            key=lambda results: results["date"],
        )
        if len(found) < 2:
            parser.error("there are not two results to compare")
        print(compare(*found[-2:]))
        return
    # Everything is checked; one or the other is measured.
    among = PROGRAMS
    if args.command == "run":
        among = COLLECTION["benchmarks"] if args.benchmarks else CONFIG["examples"]
    examples = [name for name in among if args.only in name]
    languages = args.languages.split(",")
    if not examples or not set(languages) <= set(WRITTEN):
        parser.error("no such example or language")
    # Two at once would share build/, and disturb each other.
    BUILD.mkdir(exist_ok=True)
    lock = open(BUILD / "lock", "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        raise SystemExit("another bench.py is using build/")
    if args.command == "check":
        for example in examples:
            check(example, written_in(example, languages))
        return
    if args.runs < 1 or args.compiles < 1:
        parser.error("measure at least once")
    path = None if args.noisy else args.output.with_suffix(".progress")
    if path and args.restart:
        path.unlink(missing_ok=True)
    progress = Progress(path)
    if path and not args.restart:
        progress.take_published(
            BENCHMARKS / "results" if args.benchmarks else ROOT / "results"
        )
    results = run(args, examples, languages, progress)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(results, indent=1) + "\n")
    if path:
        path.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
