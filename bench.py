#!/usr/bin/env python3
"""Compare languages: what each compiler takes to build a program, and what
the program built takes to run.

    bench.py check [NAME...]   build every program and check what it prints
    bench.py run [NAME...]     measure, and add the run to results/
    bench.py report [RESULTS]  the results as Markdown, by default the newest

A name is a program as `suite/program`, or by its name where only one suite
has it, a suite, a playlist or a language. README.md says what is measured
and how."""

import argparse
import concurrent.futures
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
import shutil
import statistics
import subprocess
import sys
import tempfile
import time
import tomllib
from pathlib import Path

from inputs import GENERATORS
from quiet import LIMITS, Guard, core_of, last_core

ROOT = Path(__file__).resolve().parent
# BENCH_BUILD lets bench.py run from a read-only checkout, such as a flake
# input that another repository imports it from.
BUILD = Path(os.environ.get("BENCH_BUILD", ROOT / "build"))
RESULTS = ROOT / "results"
LANGUAGES = tomllib.loads((ROOT / "languages.toml").read_text())["languages"]
# A program's plain version in a language is its `source`, as `main.c`: what a
# competent user would write, and the only version in the figures across
# programs. Any number of tuned versions may sit beside it, as `tuned.c`,
# `tuned2.c` or `tunedsimd.c`, each built as the plain one is and measured as a
# language of its own, `c-tuned`, `c-tuned2` or `c-tunedsimd`, after every
# plain language.
TUNED = r"tuned[a-z0-9]*"


def tuned_versions(languages):
    """A spec for each tuned version any program has, from its language's."""
    found = {}
    for language, spec in languages.items():
        suffix = spec["source"].rpartition(".")[2]
        names = {
            path.name
            for path in (ROOT / "suites").glob(f"*/*/tuned*.{suffix}")
            if re.fullmatch(rf"{TUNED}\.{suffix}", path.name)
        }
        for name in sorted(names):
            label = name.removesuffix(f".{suffix}")
            rest = label.removeprefix("tuned")
            tuned = {
                key: value
                for key, value in spec.items()
                if key not in ("baseline", "manifest", "manifest_build")
            }
            found[f"{language}-{label}"] = tuned | {
                "name": f"{spec['name']} tuned" + (f" {rest}" if rest else ""),
                "source": name,
                "build": [part.replace(spec["source"], name) for part in spec["build"]],
                "tuned": language,
            }
    return found


LANGUAGES |= tuned_versions(LANGUAGES)


def plain(language):
    """Whether a language is a plain version, which the figures across
    programs are made of, rather than a tuned one."""
    return "tuned" not in LANGUAGES[language]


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
# A suite's languages are those any of its programs is written in, in the
# order of languages.toml.
for suite, config in SUITES.items():
    config["languages"] = [
        language
        for language, spec in LANGUAGES.items()
        if any(
            (ROOT / "suites" / suite / name / spec["source"]).exists()
            for name in config["programs"]
        )
    ]
# Every program by its `suite/program`, in the suites' order.
PROGRAMS = {
    f"{suite}/{name}": spec
    for suite, config in SUITES.items()
    for name, spec in config["programs"].items()
}
# The language the figures across programs are multiples of.
BASELINE = next(name for name, spec in LANGUAGES.items() if spec.get("baseline"))
PLAYLISTS = tomllib.loads((ROOT / "playlists.toml").read_text())["playlists"]
# What a program mostly spends its time on, which each program names as its
# `focus`: a second way to group the programs, beside their suites.
FOCUSES = tomllib.loads((ROOT / "focus.toml").read_text())["focus"]
# Code shared by programs, which each uses by a relative path.
LIBRARY = ROOT / "lib"
# What makes the `fasta` input: the benchmarks game's fasta, in C.
FASTA = ROOT / "suites/benchmarks-game/fasta/main.c"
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
    return ROOT / "suites" / program


def suite_of(program):
    return program.partition("/")[0]


def written_in(program, languages):
    """Those of `languages` a program is written in: its suite's, in their
    order, that its folder has a source for."""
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


def named(name):
    """What `name` is, and the programs or languages it picks: a program as
    `suite/program` or by its name where only one suite has it, a suite, a
    playlist or a language. No two kinds share a name."""
    if name in SUITES:
        return "suite", [program for program in PROGRAMS if suite_of(program) == name]
    if name in PLAYLISTS:
        return "playlist", members(PLAYLISTS[name])
    if name in LANGUAGES:
        return "language", [name]
    if name in PROGRAMS:
        return "program", [name]
    found = [program for program in PROGRAMS if program.endswith(f"/{name}")]
    if len(found) > 1:
        raise SystemExit(f"{name} is in several suites: {', '.join(found)}")
    if found:
        return "program", found
    every = [*SUITES, *PLAYLISTS, *LANGUAGES, *PROGRAMS]
    every += [program.partition("/")[2] for program in PROGRAMS]
    near = difflib.get_close_matches(name, dict.fromkeys(every), n=6, cutoff=0.6)
    raise SystemExit(
        f"{name} names no program, suite, playlist or language"
        + (
            f"; nearby: {', '.join(near)}"
            if near
            else f". Suites: {', '.join(SUITES)}; playlists: {', '.join(PLAYLISTS)}; "
            f"languages: {', '.join(LANGUAGES)}"
        )
    )


def selected(names):
    """The programs and languages `names` pick, each in its usual order.
    Programs, suites and playlists add up, as languages do, and each narrows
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


def sized(language):
    """Whether a language builds a program for one size, which is then the
    size it must be run at."""
    return any("{size}" in part for part in LANGUAGES[language]["build"])


def build_command(program, language):
    """How a program is built in a language, before `{output}` and `{size}`
    are filled in: by its `manifest_build` where its folder has the
    language's manifest, and with any libraries its suite.toml links."""
    spec = LANGUAGES[language]
    manifest = "manifest" in spec and (folder_of(program) / spec["manifest"]).exists()
    command = spec["manifest_build"] if manifest else spec["build"]
    return command + PROGRAMS[program].get("link", {}).get(language, [])


def build_environment(language):
    """The variables a language's build is run with."""
    return {
        name: value.replace("{build}", str(BUILD))
        for name, value in LANGUAGES[language].get("environment", {}).items()
    }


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
            if sized(language):
                build(program, language, "sized", which)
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


def without_preamble(source, keyword):
    """`source`, its comments gone already, without a leading block that
    starts with `keyword` and runs to its brace's match, as Faun's
    `package {...}`, on one line or several. Braces in strings are passed
    over."""
    found = keyword and re.match(rf"\s*{re.escape(keyword)}\s*{{", source)
    if not found:
        return source
    depth, at, quote = 0, found.end() - 1, None
    while at < len(source):
        char = source[at]
        if quote:
            if char == "\\":
                at += 1
            elif char == quote:
                quote = None
        elif char in "'\"":
            quote = char
        elif char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0:
                return source[at + 1 :]
        at += 1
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


def counted(source, comment, preamble=None, checks=None):
    """What of `source` counts as its code: neither its comments, nor a
    preamble that only names its packages, nor its checks."""
    found = without_preamble(uncommented(source, comment), preamble)
    return without_checks(found, checks)


def stripped(source, comment, preamble=None, checks=None):
    """`source` as it counts, each run of white space one space."""
    found = counted(source, comment, preamble, checks)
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
    found = stripped(source, spec["comment"], spec.get("preamble"), spec.get("checks"))
    return len(gzip.compress(found.encode(), 1, mtime=0))


def lines_of_code(source, comment, preamble=None, checks=None):
    """How many lines of `source` hold something besides comments, a
    preamble and checks."""
    found = counted(source, comment, preamble, checks)
    return sum(1 for line in found.splitlines() if line.strip())


def source_lines(program, language):
    spec = LANGUAGES[language]
    source = (folder_of(program) / spec["source"]).read_text()
    return lines_of_code(
        source, spec["comment"], spec.get("preamble"), spec.get("checks")
    )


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
    return found


def contents(file):
    """A file's text, or the digest of its bytes where they are not text, as
    the binary image mandelbrot prints is."""
    try:
        return file.read_text()
    except UnicodeDecodeError:
        return hashlib.sha256(file.read_bytes()).hexdigest()


@functools.cache
def version_of(language):
    """A language's compiler as its version command names it, asked once."""
    return versions([language])[language]


def build_parts(program, language, which):
    """What a build's samples depend on, by name: the program's own sources
    and what they include, the build command, the compiler and its version,
    the machine, and how a build is measured. Each part is the same in every
    shell on one checkout and machine, so that a published sample is used
    again until one of them really changes."""
    spec = LANGUAGES[language]
    # Its own source and what that includes, not the other languages'.
    others = {other["source"] for other in LANGUAGES.values()} - {spec["source"]}
    folder = sorted(folder_of(program).iterdir())
    files = [
        file for file in folder if file.suffix != ".md" and file.name not in others
    ]
    # The code that measures, but of quiet.py only its limits, in `quiet`.
    files.append(ROOT / "tools/measure.c")
    # A program that uses the shared library depends on it too.
    source = folder_of(program) / spec["source"]
    if source.exists() and f"/{LIBRARY.name}/" in source.read_text():
        files += sorted(
            file
            for file in LIBRARY.rglob("*")
            if file.is_file() and file.suffix != ".md"
        )
    return {
        "machine": machine(),
        "build": build_command(program, language),
        # A path in the Nix store names the exact compiler where the build runs
        # it directly. Where a script runs it, the path is the shell's, so the
        # compiler's version, which names its revision, is kept too.
        "compiler": os.path.realpath(shutil.which(spec["build"][0]) or ""),
        "version": version_of(language),
        # A build command may write the size into the source.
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


def current(entry):
    """Whether a measure is of a program and source still here."""
    return (
        entry["program"] in PROGRAMS
        and entry["language"] in LANGUAGES
        and bool(written_in(entry["program"], [entry["language"]]))
    )


def computers(runs):
    """Each kind of machine `runs` were on, as `computer` names it, the one
    measured on most recently first."""
    found = []
    for results in reversed(runs):
        if computer(results) not in found:
            found.append(computer(results))
    return found


def latest(runs, keep=current, on=None):
    """The newest of each program's measures in each language in `runs`, each
    from the newest run to have it, with that run's date and its language's
    compiler. A run may measure only a suite, a program or a language, so the
    newest alone may not have them all. Only runs on the newest run's kind of
    machine are taken, since times from two machines can't be set side by
    side, and only measures that `keep` keeps: by default those of programs
    and sources still here. With `on`, a kind of machine as `computer` names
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
            merged["versions"].setdefault(language, version)
        merged["guarded"] = merged["guarded"] and results["guarded"]
        seen |= found
    return merged


def measured_on(entries, versions):
    """When `entries` of merged results were measured: each date, with any
    compiler there other than the one `versions`, the newest, names for its
    language."""
    found = {}
    for entry in entries:
        older = found.setdefault(entry["date"][:10], set())
        version = entry.get("version")
        if version and version != versions.get(entry["language"]):
            older.add(version)
    return [
        date + (f" with {', '.join(sorted(older))}" if older else "")
        for date, older in sorted(found.items())
    ]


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
                self.samples.setdefault(entry["fingerprint"], {"run": entry["run"]})
                if "build_fingerprint" in entry:
                    self.samples.setdefault(
                        entry["build_fingerprint"],
                        {
                            "compile": entry["compile"],
                            "binary_bytes": entry.get("binary_bytes"),
                        },
                    )

    def built(self, key):
        """Whether a build fingerprint has every sample it wants, and the size
        of its binary."""
        found = self.samples.get(key, {})
        taken = found.get("compile", [])
        return found.get("binary_bytes") is not None and len(taken) >= wanted(
            taken, "compile"
        )

    def ran(self, key):
        """Whether a run fingerprint has every sample it wants."""
        taken = self.samples.get(key, {}).get("run", [])
        return len(taken) >= wanted(taken)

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
        "guarded": True,
        "programs": [],
    }
    guard = Guard(PATIENCE_HOURS * 3600)
    everywhere = os.sched_getaffinity(0)
    asked = languages
    # Each program's build and run fingerprints in each language.
    every = {
        program: {
            language: (
                build_fingerprint(program, language, which),
                fingerprint(program, language, which, cpu),
            )
            for language in written_in(program, asked)
        }
        for program in programs
    }
    # A program whose samples are all kept is neither built nor run: a run
    # with nothing new to measure builds nothing.
    measuring = needing(every, progress)
    # What is measured is built and checked first, on every CPU but the core
    # that programs run on, so that nothing else runs while a sample is taken.
    # Every language of such a program is, so that they can be seen to agree.
    # The builds also warm the compilers' caches and Go's library.
    if measuring:
        prepare(measuring, asked, everywhere - core_of(cpu), which)
    for program in programs:
        keys = every[program]
        languages = list(keys)

        def lacking(kind):
            """The languages in turn, until each has the samples it wants of
            a kind, each kind kept under its own fingerprint."""
            at = 0 if kind == "compile" else 1
            for trial in range(SAMPLES[kind]):
                for language in languages:
                    taken = progress.of(keys[language][at], kind)
                    if len(taken) <= trial < wanted(taken, kind):
                        yield language

        warm = set()

        def warmed(kind, language, once, seconds):
            """Run `once` unrecorded before a language's first sample of a
            kind in this run."""
            if (kind, language) not in warm:
                warm.add((kind, language))
                warm_up(once, seconds)

        for i, language in enumerate(lacking("compile")):
            if i == 0:
                guard.wait()

            def once():
                return build(program, language, time.time_ns(), which)

            warmed("compile", language, once, BUILD_WARM_UP_SECONDS)
            progress.add(
                keys[language][0],
                "compile",
                guard.sample(once, warm=lambda: warm_up(once, BUILD_WARM_UP_SECONDS)),
            )
        # Programs run on one CPU; compilers, as in use, on them all.
        os.sched_setaffinity(0, {cpu})
        for i, language in enumerate(lacking("run")):
            if i == 0:
                guard.wait(cpu)
            command, stdin = invocation(program, language, which)

            def once():
                return measured(command, cwd=BUILD, stdin=stdin)

            warmed("run", language, once, WARM_UP_SECONDS)
            progress.add(
                keys[language][1],
                "run",
                guard.sample(once, cpu, warm=lambda: warm_up(once)),
            )
        os.sched_setaffinity(0, everywhere)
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
                    "size": PROGRAMS[program].get(which),
                    "source_bytes": source_bytes(program, language),
                    "source_lines": source_lines(program, language),
                    "binary_bytes": progress.samples[built]["binary_bytes"],
                    "compile": progress.of(built, "compile"),
                    "run": progress.of(ran, "run"),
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


def only_suite(language):
    """The one suite a language is in, or None where it is in several. Such a
    language's mean across suites is its one suite's, which the tables mark."""
    found = [
        suite for suite, config in SUITES.items() if language in config["languages"]
    ]
    return found[0] if len(found) == 1 and plain(language) else None


def does_work(program):
    """Whether a program has a size to work at. One without says nothing of how
    a language runs a program, so the means leave it out."""
    return "full" in PROGRAMS[program]


# A language that runs a program at least this many times faster than every
# other has had its compiler work the program out once, ahead of time, so
# the program says nothing of how it runs; its means leave that program out.
LEFT_OUT = 100
# What marks such a figure, and what the note under its table says.
MARK = "†"
LEFT_OUT_NOTE = (
    f"{MARK} Left out of the language's means: at least {LEFT_OUT} times faster "
    "than every other language on the program, so its compiler worked the "
    "program out once ahead of time, and one such program would sway a mean of "
    "many."
)


def left_out(entries):
    """The plain languages whose time on a program, `{language: entry}`, is at
    least LEFT_OUT times less than every other plain language's, which the
    means leave out of that program."""
    found = {
        language: time
        for language, entry in entries.items()
        if plain(language) and (time := middle(entry.get("run", []), "wall_ns"))
    }
    return {
        language
        for language, time in found.items()
        if len(found) > 1
        and all(
            other >= LEFT_OUT * time
            for name, other in found.items()
            if name != language
        )
    }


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


def plain_only(found):
    """`{language: ...}` without its tuned versions."""
    return {language: got for language, got in found.items() if plain(language)}


def speedups(by_program, metric="wall_ns"):
    """How many times faster each tuned version is than its plain one, on each
    program that has both: `{language: {tuned: {program: speedup}}}`."""
    found = {}
    for program, entries in by_program.items():
        for language, entry in entries.items():
            base = LANGUAGES[language].get("tuned")
            if base is None or base not in entries:
                continue
            tuned, plain_time = (
                middle(entry["run"], metric),
                middle(entries[base]["run"], metric),
            )
            if tuned and plain_time:
                found.setdefault(base, {}).setdefault(language, {})[program] = (
                    plain_time / tuned
                )
    return found


def plain_and_tuned(by_program):
    """The tuned versions' speedups over the plain, a row a program."""
    found = speedups(by_program)
    if not found:
        return []
    versions = [tuned for byversion in found.values() for tuned in byversion]
    programs = [
        program
        for program in by_program
        if any(program in found[LANGUAGES[v]["tuned"]][v] for v in versions)
    ]
    header = ["", *(LANGUAGES[version]["name"] for version in versions)]
    rows = [
        [
            program,
            *(
                "-"
                if (got := found[LANGUAGES[v]["tuned"]][v].get(program)) is None
                else f"{got:.2f}"
                for v in versions
            ),
        ]
        for program in programs
    ]
    rows.append(
        [
            "mean",
            *(
                f"{geometric(found[LANGUAGES[v]['tuned']][v].values()):.2f}"
                for v in versions
            ),
        ]
    )
    return [
        "## Plain and tuned",
        "How many times faster each tuned version runs than its language's plain "
        "one, on each program that has both, and the geometric mean.",
        table(header, rows),
    ]


def to_baseline(by_program, metric):
    """Each language's figure as a multiple of the baseline's on each program,
    as the site gives them: `{language: {program: ratio}}`."""
    found = {}
    for program, entries in by_program.items():
        medians = {
            language: middle(entry["run"], metric)
            for language, entry in entries.items()
        }
        base = medians.get(BASELINE)
        if not base:
            continue
        for language, value in medians.items():
            if value is not None:
                found.setdefault(language, {})[program] = value / base
    return {language: found[language] for language in LANGUAGES if language in found}


def ratio_table(rows, languages, marked=()):
    """Rows of `(label, {language: ratio})` as a table of multiples, a
    `(label, language)` in `marked` marked as left out of the means."""
    header = ["", *(LANGUAGES[language]["name"] for language in languages)]
    return table(
        header,
        [
            [
                label,
                *(
                    "-"
                    if (ratio := found.get(language)) is None
                    else f"{ratio:.2f}" + (MARK if (label, language) in marked else "")
                    for language in languages
                ),
            ]
            for label, found in rows
        ],
    )


def across(by_program):
    """Each measure in a table: each language's figure as a multiple of the
    baseline's, a row a program, and the suite's mean."""
    out = []
    for label, metric in ACROSS:
        ratios = plain_only(to_baseline(by_program, metric))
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
        means = {
            language: suite_mean(found)
            for language, found in kept(ratios, by_program).items()
        }
        marked = {
            (program.partition("/")[2], language)
            for program, entries in by_program.items()
            for language in left_out(entries)
            if language in ratios
        }
        out += [
            f"{label}:",
            ratio_table([*rows, ("mean", means)], list(ratios), marked),
        ]
    if any(left_out(entries) for entries in by_program.values()):
        out.append(LEFT_OUT_NOTE)
    return out


def across_suites(by_program):
    """Each measure in a table: each language's figure as a multiple of the
    baseline's, a row a suite, and the mean of the suites' means."""
    alone = [
        LANGUAGES[language]["name"] for language in LANGUAGES if only_suite(language)
    ]
    base = LANGUAGES[BASELINE]["name"]
    out = [
        "## Across suites",
        f"Each language's time, instructions and peak memory as a multiple of {base}'s "
        f"on each program, so {base} is 1.00 and less is better. A suite's row is the "
        "geometric mean of its programs, and the last row the mean of the suites' "
        "means, so that a large suite counts for no more than a small one. Only "
        "plain versions are in these tables; tuned ones are under Plain and tuned. "
        f"A program a language runs at least {LEFT_OUT} times faster than every other "
        f"is left out of that language's means, and marked {MARK} in its suite's "
        "tables."
        + (
            f" {', '.join(alone)} {'is' if len(alone) == 1 else 'are'} in one suite "
            f"alone, so {'its' if len(alone) == 1 else 'their'} mean is that suite's, "
            "given under each table rather than in a column that would be empty but "
            "for one row."
            if alone
            else ""
        ),
    ]
    for label, metric in ACROSS:
        ratios = kept(plain_only(to_baseline(by_program, metric)), by_program)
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
        everywhere = [language for language in ratios if not only_suite(language)]
        out += [f"{label}:", ratio_table([*rows, ("mean", overall)], everywhere)]
        by_suite = {}
        for language in ratios:
            if (suite := only_suite(language)) and language in overall:
                by_suite.setdefault(suite, []).append(
                    f"{LANGUAGES[language]['name']} {overall[language]:.2f}"
                )
        out += [
            f"In {SUITES[suite]['name']} alone: {', '.join(found)}."
            for suite, found in by_suite.items()
        ]
    return out


def report(results):
    by_program = {}
    for entry in results["programs"]:
        # Results can be older than the last program or source taken out.
        if current(entry):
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
    out += plain_and_tuned(by_program)
    for suite, config in SUITES.items():
        mine = {
            program: entries
            for program, entries in by_program.items()
            if suite_of(program) == suite
        }
        if not mine:
            continue
        runs = measured_on(
            [entry for entries in mine.values() for entry in entries.values()],
            results["versions"],
        )
        out += [
            f"## {config['name']}",
            f"[{config['name']}](suites/{suite}), as its README says."
            + (f" Measured {' and '.join(runs)}." if runs else "")
            + f" Each language's figures as a multiple of {LANGUAGES[BASELINE]['name']}'s"
            " on each program:",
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
                    ("gz", SIZE[:1]),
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
                    ("Mem.", SIZE),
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
    for command in ("check", "run"):
        commands.add_parser(command).add_argument(
            "names", nargs="*", help="by default every program in every language"
        )
    commands.add_parser("report").add_argument(
        "results", type=Path, nargs="*", help="by default the newest of results/"
    )
    args = parser.parse_args()

    if args.command == "report":
        runs = [json.loads(path.read_text()) for path in args.results]
        found = latest(sorted(runs, key=lambda results: results["date"]) or published())
        if not found:
            parser.error("there are no results to report")
        sys.stdout.write(report(found))
        return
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
    progress.take_published(RESULTS)
    results = run(programs, languages, progress)
    RESULTS.mkdir(exist_ok=True)
    stamp = datetime.datetime.now(datetime.UTC).strftime("%Y-%m-%d-%H%M")
    (RESULTS / f"{stamp}.json").write_text(json.dumps(results, indent=1) + "\n")
    path.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
