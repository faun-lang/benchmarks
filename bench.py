#!/usr/bin/env python3
"""Compare languages: what each compiler takes to build a program, and what
the program built takes to run.

    bench.py check [NAME...]   build every program and check what it prints
    bench.py run [NAME...]     measure, and add the run to results/

A name is a program, a pattern, an origin or a language. README.md says what is measured
and how."""

import argparse
import concurrent.futures
import contextlib
import datetime
import difflib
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
import shlex
import shutil
import statistics
import subprocess
import sys
import tempfile
import time
import tomllib
from pathlib import Path

from inputs import GENERATORS
from quiet import LIMITS, Guard, can_judge, core_of, huge_pages, last_core

ROOT = Path(__file__).resolve().parent
BUILD = ROOT / "build"
RESULTS = ROOT / "results"
# A file system whose files are only ever in memory.
MEMORY = "/dev/shm"
LANGUAGES = tomllib.loads((ROOT / "languages.toml").read_text())["languages"]
# Where the programs come from.
ORIGINS = tomllib.loads((ROOT / "origins.toml").read_text())["origins"]
# Every program, a folder in `programs` with its program.toml, by origin and
# then by name.
PROGRAMS = dict(
    sorted(
        (
            (path.parent.name, tomllib.loads(path.read_text()))
            for path in (ROOT / "programs").glob("*/program.toml")
        ),
        key=lambda item: (list(ORIGINS).index(item[1]["origin"]), item[0]),
    )
)
# An origin's programs, and its languages: those any of them is written in,
# in the order of languages.toml.
for origin, config in ORIGINS.items():
    config["programs"] = [
        program for program, spec in PROGRAMS.items() if spec["origin"] == origin
    ]
    config["languages"] = [
        language
        for language, spec in LANGUAGES.items()
        if any(
            (ROOT / "programs" / program / spec["source"]).exists()
            for program in config["programs"]
        )
    ]
# The language the figures across programs are multiples of.
BASELINE = next(name for name, spec in LANGUAGES.items() if spec.get("baseline"))
# The kinds of work a program does, which each program names as its
# `patterns`, the one it mostly does first.
PATTERNS = tomllib.loads((ROOT / "patterns.toml").read_text())["patterns"]
# What makes the `fasta` input: the benchmarks game's fasta, in C.
FASTA = ROOT / "programs/fasta/main.c"
TIMEOUT = 600
# How many samples of a program's runs and of its builds are taken, fewer
# where the first took over LONG_NS, and how long a run waits for quiet in all
# before it gives up. A build varies less than a run: in the run of 2026-12-16
# the first of five builds over a second was never more than 2% from their
# median, so one is taken.
SAMPLES = {"run": 5, "compile": 3}
LONG_SAMPLES = {"run": 3, "compile": 1}
# How long a program, or its build, is run unrecorded before its samples, and
# again after any wait for quiet: run again and again until this has passed,
# at least once. One run alone was not enough. A first sample was the slowest
# of its samples in 41% of runs and 26% of builds, where chance gives 20%, as
# caches and the page cache fill; and the core starts at a low clock after
# idling, which a program of a few milliseconds ends before it raises, so its
# samples after a wait ran up to a fifth slower than back to back.
WARM_UP_SECONDS = 0.5
BUILD_WARM_UP_SECONDS = 0.5
LONG_NS = 1e9
PATIENCE_HOURS = 12
# How much slower than the fastest clock of a program's samples another's may
# be. Now and then a core runs a whole sample a fifth slower than the others,
# for reasons no counter gives, and where most of five did, so did the median.
# Such a sample is left out and another taken, until there have been TRIES
# times as many as wanted. The results keep those left out, as `dropped`.
CLOCK_SPREAD = 0.05
TRIES = 3
# Each sample of a program is started with this much more in its environment
# than the one before, which moves its stack: some run half as slow again at
# one address as at another, and one environment would show only one of them.
SHIFT_BYTES = 816
# Samples kept from earlier runs stand beside new ones only while the machine
# runs a program as it did, so a run first times one of each language again,
# and stops where a median has moved by more than this.
DRIFT = 0.03
# The programs that can tell: long enough to time well, and soon run.
STEADY_NS = 1e8, 1e9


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


def measured(command, cwd=None, stdin=None, alone=False, environment=None):
    """What `command` took, as tools/measure.c says, run with `environment`
    added to this one's. `alone` runs it in a cgroup of its own, so
    `cgroup_bytes` is its whole process tree's peak."""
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
                env=os.environ | (environment or {}),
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
    return ROOT / "programs" / program


def origin_of(program):
    return PROGRAMS[program]["origin"]


def written_in(program, languages):
    """Those of `languages` a program is written in: its origin's, in their
    order, that its folder has a source for."""
    return [
        language
        for language in ORIGINS[origin_of(program)]["languages"]
        if language in languages
        and (folder_of(program) / LANGUAGES[language]["source"]).exists()
    ]


def having(pattern):
    """The programs that do a pattern, whether first or among others."""
    return [
        program for program, spec in PROGRAMS.items() if pattern in spec["patterns"]
    ]


def named(name):
    """What `name` is, and the programs or languages it picks: a program, a
    pattern, an origin or a language. No two kinds share a name."""
    if name in PATTERNS:
        return "pattern", having(name)
    if name in ORIGINS:
        return "origin", ORIGINS[name]["programs"]
    if name in LANGUAGES:
        return "language", [name]
    if name in PROGRAMS:
        return "program", [name]
    every = [*PATTERNS, *ORIGINS, *LANGUAGES, *PROGRAMS]
    near = difflib.get_close_matches(name, every, n=6, cutoff=0.6)
    raise SystemExit(
        f"{name} names no program, pattern, origin or language"
        + (
            f"; nearby: {', '.join(near)}"
            if near
            else f". Patterns: {', '.join(PATTERNS)}; origins: {', '.join(ORIGINS)}; "
            f"languages: {', '.join(LANGUAGES)}"
        )
    )


def selected(names):
    """The programs and languages `names` pick, each in its usual order.
    Programs, patterns and origins add up, as languages do, and each narrows
    the other: `n-body faun` is Faun's n-body. Naming none of one leaves all."""
    picked = {}
    for name in names:
        kind, found = named(name)
        picked.setdefault(kind == "language", set()).update(found)
    languages = [
        language for language in LANGUAGES if language in picked.get(True, LANGUAGES)
    ]
    programs = [
        program
        for program in PROGRAMS
        if program in picked.get(False, PROGRAMS) and written_in(program, languages)
    ]
    if not programs:
        raise SystemExit(f"{' '.join(names)} picks no program in any language")
    return programs, languages


def build_environment(language):
    """The variables a language's build is run with."""
    return {
        name: value.replace("{build}", str(BUILD))
        for name, value in LANGUAGES[language].get("environment", {}).items()
    }


def build(program, language, nonce):
    """Build a program from scratch, returning what that took. The source is
    copied to a new folder and ends in a comment of its own, so no compiler's
    cache can answer for it."""
    spec = LANGUAGES[language]
    output = binary(program, language)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.unlink(missing_ok=True)
    with tempfile.TemporaryDirectory(prefix="bench-") as directory:
        folder = Path(directory) / folder_of(program).relative_to(ROOT)
        shutil.copytree(folder_of(program), folder)
        with open(folder / spec["source"], "a") as source:
            source.write(f"{spec['comment']} build {os.getpid()} {nonce}\n")
        command = [
            part.replace("{output}", str(output))
            for part in LANGUAGES[language]["build"]
        ]
        return measured(
            command, cwd=folder, alone=True, environment=build_environment(language)
        )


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


@contextlib.contextmanager
def in_memory(program, which):
    """A folder in memory with a copy of the file `program` reads, if any. How
    long a file on a disk takes to read depends on what its file system has
    kept of it, which changes from day to day and even between two samples."""
    spec = PROGRAMS[program]
    with tempfile.TemporaryDirectory(prefix="bench-", dir=MEMORY) as folder:
        if "input" in spec and which in spec:
            shutil.copy(made_input(spec["input"], int(spec[which])), folder)
        elif "file" in spec:
            shutil.copy(folder_of(program) / spec["file"], folder)
        yield Path(folder)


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


def wanted(samples, kind="run"):
    """How many samples of a `kind` to take, given those taken: fewer where
    the first took over a second, since a long sample varies less."""
    long = samples and samples[0]["wall_ns"] > LONG_NS
    return (LONG_SAMPLES if long else SAMPLES)[kind]


def clock(sample):
    """The cycles in user space a second of a sample, or None without a count
    of them. A sample that spent longer in the kernel reads lower too: the
    kernel's own cycles take a privilege to count, and its share of the time
    is only an estimate, too rough to divide by the rest."""
    if not sample.get("cycles") or not sample.get("cpu_ns"):
        return None
    return sample["cycles"] / sample["cpu_ns"]


def at_full_clock(samples):
    """The samples whose clock was near the fastest of them."""
    fastest = max((clock(sample) or 0 for sample in samples), default=0)
    return [
        sample
        for sample in samples
        if (clock(sample) or fastest) >= (1 - CLOCK_SPREAD) * fastest
    ]


def chosen(samples):
    """The samples of a program that count, as many as are wanted: the first
    at full clock, and where there were never enough, those nearest to it."""
    count = wanted(samples)
    steady = at_full_clock(samples)
    if len(steady) < count:
        steady = sorted(samples, key=lambda sample: -(clock(sample) or 0))
    return steady[:count]


def enough(samples):
    """Whether a program has as many samples as it wants, or as it gets."""
    count = wanted(samples)
    return len(at_full_clock(samples)) >= count or len(samples) >= TRIES * count


def dropped(samples):
    """The samples of a program that `chosen` leaves out."""
    kept = {id(sample) for sample in chosen(samples)}
    return [sample for sample in samples if id(sample) not in kept]


def shifted(trial):
    """What the environment of a program's sample number `trial` has more."""
    return {"BENCH_SHIFT": "x" * (SHIFT_BYTES * (trial % SAMPLES["run"]))}


def inputs(programs, sizes):
    """The inputs `programs` read at `sizes`, as `(kind, size)`."""
    return {
        (spec["input"], int(spec[which]))
        for spec in (PROGRAMS[program] for program in programs)
        for which in sizes
        if "input" in spec and which in spec
    }


def prepare(programs, languages, cpus, which=None):
    """Build and check every program in each of `languages`, in parallel on
    `cpus`, its inputs made first. With `which`, also build each at that size
    where the size is built in, and see that the languages agree at it, where
    there is no committed output to hold them to."""
    # Even a single selected language has to agree with the baseline at
    # measurement size. Only the requested languages get timed.
    if which:
        languages = [*languages, BASELINE]
    build_tool(ROOT / "tools/measure.c", "measure")
    build_tool(FASTA, "fasta")
    everywhere = os.sched_getaffinity(0)
    # The pool's threads, and all they start, take this thread's CPUs.
    os.sched_setaffinity(0, cpus)
    pool = concurrent.futures.ThreadPoolExecutor(len(cpus))
    try:
        sizes = ["check"] + ([which] if which else [])
        for made in pool.map(lambda kind: made_input(*kind), inputs(programs, sizes)):
            pass

        def ready(program, language):
            check(program, [language])
            if not which:
                return None
            return hashlib.sha256(printed(program, language, which)).digest()

        answers = {
            (program, language): pool.submit(ready, program, language)
            for program in programs
            for language in written_in(program, languages)
        }
        answers = {pair: future.result() for pair, future in answers.items()}
    finally:
        pool.shutdown(cancel_futures=True)
        os.sched_setaffinity(0, everywhere)
    for program in programs if which else []:
        found = {
            answers[program, language] for language in written_in(program, languages)
        }
        if len(found) != 1:
            raise SystemExit(f"{program}: the languages disagree at the {which} size")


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
        source = without_hash_comments(source)
    return source


def without_checks(source, keyword):
    """`source`, its comments gone already, without its statements that start
    with `keyword`, as Faun's `expect`, at the top level or in a block: each
    is dropped whole, with the lines it runs on to, while a bracket it opened
    is open or the lines are indented deeper than its own."""
    if not keyword:
        return source
    lines, kept, at = source.split("\n"), [], 0
    start = re.compile(rf"^(\s*){re.escape(keyword)}\b")
    while at < len(lines):
        found = start.match(lines[at])
        if not found:
            kept.append(lines[at])
            at += 1
            continue
        indent, depth = len(found[1]), 0
        while True:
            depth += bracket_depth(lines[at])
            at += 1
            if at >= len(lines):
                break
            following = lines[at]
            deeper = len(following) - len(following.lstrip()) > indent
            if depth <= 0 and not (following.strip() and deeper):
                break
    return "\n".join(kept)


def bracket_depth(line):
    """How many more brackets `line` opens than it closes, those in strings
    passed over."""
    depth, quote, at = 0, None, 0
    while at < len(line):
        char = line[at]
        if quote:
            if char == "\\":
                at += 1
            elif char == quote:
                quote = None
        elif char in "'\"":
            quote = char
        elif char in "([{":
            depth += 1
        elif char in ")]}":
            depth -= 1
        at += 1
    return depth


def counted(source, comment, checks=None):
    """What of `source` counts as its code: neither its comments nor its
    checks."""
    return without_checks(uncommented(source, comment), checks)


def stripped(source, comment, checks=None):
    """`source` as it counts, each run of white space one space."""
    found = counted(source, comment, checks)
    return re.sub(r"\s+", " ", found).strip()


def without_hash_comments(source):
    """`source` without its comments from `#` to the end of the line. Strings
    are quoted by `'` or `"`, and a string's `${...}` holds code, which may
    hold strings and braces."""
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
    found = stripped(source, spec["comment"], spec.get("checks"))
    return len(gzip.compress(found.encode(), 1, mtime=0))


def lines_of_code(source, comment, checks=None):
    """How many lines of `source` hold something besides comments and
    checks."""
    found = counted(source, comment, checks)
    return sum(1 for line in found.splitlines() if line.strip())


def source_lines(program, language):
    spec = LANGUAGES[language]
    source = (folder_of(program) / spec["source"]).read_text()
    return lines_of_code(source, spec["comment"], spec.get("checks"))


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


def commit():
    """This repo's commit, with `-dirty` where files differ from it, or None
    outside a checkout."""
    if not shutil.which("git"):
        return None
    done = subprocess.run(
        ["git", "describe", "--always", "--dirty", "--exclude=*", "--abbrev=40"],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    return done.stdout.strip() or None


def versions(languages):
    found = {}
    for language in languages:
        done = subprocess.run(
            LANGUAGES[language]["version"], capture_output=True, text=True, check=True
        )
        found[language] = done.stdout.splitlines()[0]
    return found


def contents(file):
    """A file's text, or the digest of its bytes where they are not text, as
    the binary image mandelbrot prints is."""
    try:
        return file.read_text()
    except UnicodeDecodeError:
        return hashlib.sha256(file.read_bytes()).hexdigest()


def build_line(language):
    """A language's build command as a shell would read it; a script given to
    `sh -ec` as its lines, joined, with `{output}` for the argument it takes."""
    build = LANGUAGES[language]["build"]
    if build[:2] == ["sh", "-ec"]:
        script, *_ = build[2:]
        lines = script.strip().splitlines()
        return "; ".join(lines).replace('"$0"', "{output}")
    return shlex.join(build)


@functools.cache
def version_of(language):
    """A language's compiler as its version command names it, asked once."""
    return versions([language])[language]


def own_files(program, language):
    """The files a program's build in `language` reads: its source and what
    that includes, not the other languages' sources or the docs, nor what a
    tool left hidden beside them, such as Zig's cache."""
    others = {other["source"] for other in LANGUAGES.values()}
    others -= {LANGUAGES[language]["source"]}
    return [
        file
        for file in sorted(folder_of(program).iterdir())
        if file.is_file()
        and not file.name.startswith(".")
        and file.suffix not in (".md", ".toml")
        and file.name not in others
    ]


def source_digest(program, language):
    """A digest of the files a program's build in `language` reads, by which
    a measure is known to be of the code here."""
    return digest(
        [(file.name, contents(file)) for file in own_files(program, language)]
    )


def build_parts(program, language, which):
    """What a build's samples depend on, by name: the program's own sources
    and what they include, the build command, the compiler and its version,
    the machine, and how a build is measured. Each part is the same in every
    shell on one checkout and machine, so that a published sample is used
    again until one of them really changes."""
    spec = LANGUAGES[language]
    # The code that measures, but of quiet.py only its limits, in `quiet`.
    files = own_files(program, language) + [ROOT / "tools/measure.c"]
    return {
        "machine": machine(),
        "build": LANGUAGES[language]["build"],
        # A path in the Nix store names the exact compiler where the build runs
        # it directly. Where a script runs it, the path is the shell's, so the
        # compiler's version, which names its revision, is kept too.
        "compiler": os.path.realpath(shutil.which(spec["build"][0]) or ""),
        "version": version_of(language),
        # No build depends on it, but samples taken so far are known with it.
        "size": PROGRAMS[program].get(which, PROGRAMS[program].get("args")),
        "files": [(file.name, contents(file)) for file in files],
        "quiet": LIMITS,
        "warm-up": BUILD_WARM_UP_SECONDS,
    }


def fingerprint_parts(program, language, which, cpu):
    """What a program's run samples depend on, by name: its build, and how
    it is run and measured: on which CPU, at what size, on what input, and
    with what warm-up and limits of quiet."""
    kind = PROGRAMS[program].get("input")
    return {
        "build": build_fingerprint(program, language, which),
        "cpu": cpu,
        "size": PROGRAMS[program].get(which, PROGRAMS[program].get("args")),
        "input": inspect.getsource(GENERATORS[kind])
        if kind and kind != "fasta"
        else None,
        "fasta": contents(FASTA) if kind == "fasta" else None,
        "quiet": LIMITS,
        "warm-up": WARM_UP_SECONDS,
        "read from": MEMORY,
        "clock": CLOCK_SPREAD,
        "shift": SHIFT_BYTES,
    }


def digest(parts):
    return hashlib.sha256(json.dumps(parts, sort_keys=True).encode()).hexdigest()


def build_fingerprint(program, language, which):
    """What a build's samples depend on, as a digest: build samples with one
    fingerprint can be mixed, whenever they were taken."""
    return digest(build_parts(program, language, which))


def fingerprint(program, language, which, cpu):
    """What a program's run samples depend on, as a digest: run samples with
    one fingerprint can be mixed, whenever they were taken."""
    return digest(fingerprint_parts(program, language, which, cpu))


def published(folder=RESULTS):
    """Every run published in `folder`, the oldest first."""
    found = [json.loads(path.read_text()) for path in folder.glob("*.json")]
    return sorted(found, key=lambda results: results["date"])


def computer(results):
    """Which kind of machine a run was on. Runs before `arch` was kept were
    all on x86-64."""
    return results["machine"].get("cpu"), results.get("arch", "x86_64")


def still_here(entry):
    """Whether a measure is of a program and language still here. One of a
    source edited since is, until it is measured again: `edited` says so."""
    return entry["program"] in PROGRAMS and bool(
        written_in(entry["program"], [entry["language"]])
    )


def edited(entry):
    """Whether a program's source has changed since `entry` measured it."""
    return entry.get("source") != source_digest(entry["program"], entry["language"])


def computers(runs):
    """Each kind of machine `runs` were on, as `computer` names it, the one
    measured on most recently first."""
    found = []
    for results in reversed(runs):
        if computer(results) not in found:
            found.append(computer(results))
    return found


def latest(runs, keep=still_here, on=None):
    """The newest of each program's measures in each language in `runs`, each
    from the newest run to have it, with that run's date and its language's
    compiler. A run may measure only an origin, a program or a language, so the
    newest alone may not have them all. Only runs on the newest run's kind of
    machine are taken, since times from two machines can't be set side by
    side, and only measures that `keep` keeps: by default those of programs
    and languages still here. With `on`, a kind of machine as `computer` names
    it, its runs are taken instead. A run says how it was measured, as
    whether it waited for quiet, only where it gives a measure."""
    if on is not None:
        runs = [results for results in runs if computer(results) == on]
    if not runs:
        return None
    newest = runs[-1]
    merged = newest | {"versions": {}, "programs": []}
    seen = set()
    for results in reversed(runs):
        if computer(results) != computer(newest):
            continue
        found = {
            (entry["program"], entry["language"])
            for entry in results["programs"]
            if keep(entry)
        } - seen
        if not found:
            continue
        merged["programs"] += [
            entry
            | {
                "date": results["date"],
                "version": results["versions"].get(entry["language"]),
            }
            for entry in results["programs"]
            if (entry["program"], entry["language"]) in found
        ]
        for language, version in results["versions"].items():
            if language in LANGUAGES:
                merged["versions"].setdefault(language, version)
        merged["guarded"] = merged["guarded"] and results["guarded"]
        seen |= found
    return merged


class Progress:
    """The samples taken so far, kept in a file so that a run which stopped
    can be taken up again."""

    def __init__(self, path):
        self.path = path
        self.samples = {}
        if path.exists():
            self.samples = json.loads(path.read_text())

    def take_published(self, folder):
        """Use the samples published in `folder` too, the newest first, so
        that a run measures only what changed since: a build's under its
        build fingerprint, and a program's runs under its own. An entry from
        before builds had a fingerprint of their own gives its runs alone."""
        for results in reversed(published(folder)):
            for entry in results["programs"]:
                self.samples.setdefault(
                    entry["fingerprint"],
                    {
                        "run": entry["run"],
                        "dropped": entry.get("dropped", {}).get("run", []),
                        "chosen": True,
                    },
                )
                if "build_fingerprint" in entry:
                    self.samples.setdefault(
                        entry["build_fingerprint"],
                        {
                            "compile": entry["compile"],
                            "dropped": entry.get("dropped", {}).get("compile", []),
                            "binary_bytes": entry.get("binary_bytes"),
                        },
                    )

    def built(self, key):
        """Whether a build fingerprint has every sample it wants, and the size
        of its binary."""
        found = self.samples.get(key, {})
        return found.get("binary_bytes") is not None and self.compiled(key)

    def compiled(self, key):
        """Whether a build fingerprint has every sample it wants."""
        taken = self.samples.get(key, {}).get("compile", [])
        return len(taken) >= wanted(taken, "compile")

    def ran(self, key):
        """Whether a run fingerprint has every sample it wants. Published
        samples are those that were chosen, and want no more."""
        found = self.samples.get(key, {})
        taken = found.get("run", [])
        if found.get("chosen"):
            return len(taken) >= wanted(taken)
        return enough(taken)

    def complete(self, keys):
        """Whether a program in a language, by its build and run
        fingerprints, has every sample it wants, so that nothing of it is
        built again."""
        build, run = keys
        return self.built(build) and self.ran(run)

    def keep(self, key, name, value):
        self.samples.setdefault(key, {})[name] = value
        self.save()

    def of(self, key, kind):
        return self.samples.setdefault(key, {}).setdefault(kind, [])

    def add(self, key, kind, sample):
        self.of(key, kind).append(sample)
        self.save()

    def save(self):
        # Renamed into place, so stopping midway leaves the last one whole.
        partial = self.path.with_suffix(".partial")
        partial.write_text(json.dumps(self.samples))
        partial.rename(self.path)


def needing(every, progress):
    """The programs with a language whose samples are not all kept, given
    each program's fingerprint in each of its languages."""
    return [
        program
        for program, keys in every.items()
        if not all(progress.complete(pair) for pair in keys.values())
    ]


def warm_up(once, seconds=WARM_UP_SECONDS):
    """Run `once` again and again, unrecorded, until `seconds` have passed,
    and at least once: long enough for the caches to fill and the core's clock
    to rise from idle."""
    until = time.monotonic() + seconds
    once()
    while time.monotonic() < until:
        once()


def references(every, progress):
    """For each language, the program whose kept samples vary least, of those
    that take long enough to tell, as `{(program, language): samples}`."""
    found = {}
    for program, keys in every.items():
        for language, (_, ran) in keys.items():
            if not progress.ran(ran):
                continue
            samples = progress.of(ran, "run")
            times = [sample["wall_ns"] for sample in samples]
            if STEADY_NS[0] <= min(times) and max(times) <= STEADY_NS[1]:
                spread = max(times) / min(times)
                found.setdefault(language, []).append((spread, program, samples))
    return {
        (program, language): samples
        for language, programs in found.items()
        for _, program, samples in [min(programs, key=lambda item: item[:2])]
    }


def hold_to(kept, retake):
    """Stop where `retake(program, language)`, new samples of a program whose
    kept ones are in `kept`, says that the machine no longer runs it alike.
    Otherwise how many times as long each took, for the results to say."""
    found = []
    for (program, language), samples in kept.items():
        then = middle(samples, "wall_ns")
        ratio = middle(retake(program, language), "wall_ns") / then
        print(
            f"{program} in {language} takes {ratio:.3f} times what it did",
            file=sys.stderr,
            flush=True,
        )
        if abs(ratio - 1) > DRIFT:
            raise SystemExit(
                "the machine has changed since the samples kept were taken, so new "
                "ones can't be set beside them. Find what changed and undo it, or "
                "measure everything again with --afresh"
            )
        found.append({"program": program, "language": language, "ratio": ratio})
    return found


def run(programs, languages, progress):
    which, cpu = "full", last_core()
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
        "cpu": cpu,
        "guarded": can_judge(),
        "huge_pages": huge_pages(),
        "commit": commit(),
        "drift": [],
        "programs": [],
    }
    if not results["guarded"]:
        print(
            "This machine keeps no counters to judge quiet by: measuring "
            "without waiting, as a preview.",
            file=sys.stderr,
        )
    guard = Guard(PATIENCE_HOURS * 3600 if results["guarded"] else None)
    everywhere = os.sched_getaffinity(0)
    asked = languages

    def fingerprints(programs, languages):
        """Each program's build and run fingerprints in each language."""
        return {
            program: {
                language: (
                    build_fingerprint(program, language, which),
                    fingerprint(program, language, which, cpu),
                )
                for language in written_in(program, languages)
            }
            for program in programs
        }

    every = fingerprints(programs, asked)
    # A program whose samples are all kept is neither built nor run: a run
    # with nothing new to measure builds nothing.
    measuring = needing(every, progress)
    # What is measured is built and checked first, on every CPU but the core
    # that programs run on, so that nothing else runs while a sample is taken.
    # Every language of such a program is, so that they can be seen to agree.
    # The builds also warm the compilers' caches and Go's library.
    if measuring:
        prepare(measuring, asked, everywhere - core_of(cpu), which)

    def sample(program, language, folder, trial, new, drop=None):
        """A program's sample number `trial`, after a warm-up where it is a
        `new` one's first. Programs run on one CPU; compilers, as in use, on
        them all."""
        command, stdin = invocation(program, language, which)
        stdin = stdin and folder / stdin.name

        def once():
            return measured(
                command, cwd=folder, stdin=stdin, environment=shifted(trial)
            )

        os.sched_setaffinity(0, {cpu})
        try:
            if new:
                warm_up(once)
            return guard.sample(once, cpu, warm=lambda: warm_up(once), drop=drop)
        finally:
            os.sched_setaffinity(0, everywhere)

    def retake(program, language):
        """New samples of a program whose kept ones are not to be added to."""
        build(program, language, 0)
        guard.wait(cpu)
        taken = []
        with in_memory(program, which) as folder:
            while not enough(taken):
                trial = len(taken)
                taken.append(sample(program, language, folder, trial, trial == 0))
        return chosen(taken)

    # Whatever is measured is set beside every language's kept samples, those
    # of languages this run was not asked for among them.
    if measuring:
        kept = references(fingerprints(PROGRAMS, LANGUAGES), progress)
        results["drift"] = hold_to(kept, retake)
    for program in programs:
        keys = every[program]
        languages = list(keys)

        def lacking(kind):
            """The languages in turn, until each has the samples it wants of
            a kind, each kind kept under its own fingerprint."""
            at, has = (0, progress.compiled) if kind == "compile" else (1, progress.ran)
            for trial in range(TRIES * SAMPLES[kind]):
                # Reverse alternate rounds to balance early and late slots.
                for language in reversed(languages) if trial % 2 else languages:
                    key = keys[language][at]
                    if len(progress.of(key, kind)) <= trial and not has(key):
                        yield language

        warm = set()

        def first(kind, language):
            """Whether this is a language's first sample of a kind in this
            run, which a warm-up comes before."""
            new = (kind, language) not in warm
            warm.add((kind, language))
            return new

        for i, language in enumerate(lacking("compile")):
            if i == 0:
                guard.wait()

            def once():
                return build(program, language, time.time_ns())

            if first("compile", language):
                warm_up(once, BUILD_WARM_UP_SECONDS)
            progress.add(
                keys[language][0],
                "compile",
                guard.sample(
                    once,
                    warm=lambda: warm_up(once, BUILD_WARM_UP_SECONDS),
                    drop=functools.partial(
                        progress.add, keys[language][0], "dropped"
                    ),
                ),
            )
        if program in measuring:
            with in_memory(program, which) as folder:
                for i, language in enumerate(lacking("run")):
                    if i == 0:
                        guard.wait(cpu)
                    ran = keys[language][1]
                    trial, new = len(progress.of(ran, "run")), first("run", language)
                    drop = functools.partial(progress.add, ran, "dropped")
                    taken = sample(program, language, folder, trial, new, drop)
                    progress.add(ran, "run", taken)
        for language in languages:
            built, ran = keys[language]
            if program in measuring:
                size = binary(program, language).stat().st_size
                progress.keep(built, "binary_bytes", size)
            results["programs"].append(
                {
                    "program": program,
                    "language": language,
                    "fingerprint": ran,
                    "build_fingerprint": built,
                    "source": source_digest(program, language),
                    "size": PROGRAMS[program].get(which),
                    "source_bytes": source_bytes(program, language),
                    "source_lines": source_lines(program, language),
                    "binary_bytes": progress.samples[built]["binary_bytes"],
                    "compile": progress.of(built, "compile"),
                    "run": chosen(progress.of(ran, "run")),
                    # Those another program disturbed, and of the runs those
                    # `chosen` left out.
                    "dropped": {
                        "compile": progress.of(built, "dropped"),
                        "run": progress.of(ran, "dropped")
                        + dropped(progress.of(ran, "run")),
                    },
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
# A ratio is written to a hundredth whatever it is beside, but for a column
# that runs to thousands.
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
            # Hundredths, but for a column that runs to thousands of times,
            # where they would add nothing and widen it.
            self.decimals = 2 if most < 1000 else 0
        elif self.scale == 1:
            self.decimals = 0

    def headed(self, label):
        return f"{label} ({self.unit})" if self.unit else label

    def write(self, value):
        return "-" if value is None else f"{value / self.scale:,.{self.decimals}f}"


def geometric(values):
    values = list(values)
    return math.prod(values) ** (1 / len(values)) if values else None


def does_work(program):
    """Whether a program has a size to work at. One without says nothing of how
    a language runs a program, so the means leave it out."""
    return "full" in PROGRAMS[program]


# A language that runs a program at least this many times faster than every
# other, or slower, is not doing the work the others do: a compiler that far
# ahead has found a way to skip or share most of it. Its means leave that
# program out.
LEFT_OUT = 20
# What marks such a figure.
MARK = "†"


def left_out(entries):
    """The languages whose time on a program, `{language: entry}`, is at
    least LEFT_OUT times less than every other language's, or more, which the
    means leave out of that program."""
    found = {
        language: time
        for language, entry in entries.items()
        if (time := middle(entry.get("run", []), "wall_ns"))
    }
    gone = set()
    for language, time in found.items():
        others = [other for name, other in found.items() if name != language]
        if others and (
            min(others) >= LEFT_OUT * time or time >= LEFT_OUT * max(others)
        ):
            gone.add(language)
    return gone


# How much memory the baseline must use for a program to count in a mean of
# memory: several times what any language's empty process holds, since below
# that the figure is of how a program starts and not of what it keeps.
MEMORY_FLOOR = 10e6


def too_small(entries):
    """Whether a program, `{language: entry}`, holds too little for its memory
    to say how a language keeps data."""
    held = middle(entries.get(BASELINE, {}).get("run", []), "rss_bytes")
    return held is None or held < MEMORY_FLOOR


def kept(ratios, by_program):
    """`{language: {program: ratio}}` without what `left_out` leaves out."""
    gone = {program: left_out(entries) for program, entries in by_program.items()}
    return {
        language: {
            program: ratio
            for program, ratio in found.items()
            if language not in gone.get(program, ())
        }
        for language, found in ratios.items()
    }


def programs_mean(ratios):
    """The geometric mean of programs' ratios, `{program: ratio}`, of those
    that do work, each program counting once."""
    return geometric(ratio for program, ratio in ratios.items() if does_work(program))


def mean_range(ratios):
    """The 95% confidence interval of `programs_mean`, were these programs
    drawn at random: two standard errors either side of it, on a log scale, or
    None of fewer than two programs."""
    logs = [math.log(r) for program, r in ratios.items() if does_work(program)]
    if len(logs) < 2:
        return None
    middle, error = statistics.mean(logs), statistics.stdev(logs) / len(logs) ** 0.5
    return math.exp(middle - 2 * error), math.exp(middle + 2 * error)


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    commands = parser.add_subparsers(dest="command", required=True)
    for command in ("check", "run"):
        commands.add_parser(command).add_argument(
            "names", nargs="*", help="by default every program in every language"
        )
    commands.choices["run"].add_argument(
        "--afresh", action="store_true", help="use no published sample again"
    )
    args = parser.parse_args()
    programs, languages = selected(args.names)
    # Two at once would share build/, and disturb each other.
    BUILD.mkdir(exist_ok=True)
    lock = open(BUILD / "lock", "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        raise SystemExit("another bench.py is using build/")
    if args.command == "check":
        prepare(programs, languages, os.sched_getaffinity(0))
        return
    # Samples are kept as they are taken, so a run that stops goes on from
    # there, and published ones are used again where nothing they depend on
    # has changed.
    path = BUILD / "full.progress"
    progress = Progress(path)
    if not args.afresh:
        progress.take_published(RESULTS)
    results = run(programs, languages, progress)
    RESULTS.mkdir(exist_ok=True)
    stamp = datetime.datetime.now(datetime.UTC).strftime("%Y-%m-%d-%H%M%S")
    (RESULTS / f"{stamp}.json").write_text(json.dumps(results, indent=2) + "\n")
    path.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
