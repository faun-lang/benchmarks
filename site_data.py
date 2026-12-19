"""Give Zola what the results site shows, from the files that already hold it.

    site_data.py            the newest results in results/
    site_data.py RESULTS    the results given

Writes site/data.json, and a page in site/content for the overall results,
each suite, playlist and program, and the methodology. None of it is committed."""

import json
import math
import re
import shutil
import statistics
import sys
from html import escape
from pathlib import Path

from bench import (
    BASELINE,
    BUILD_WARM_UP_SECONDS,
    COUNT,
    FOCUSES,
    LANGUAGES,
    LEFT_OUT_NOTE,
    LONG_SAMPLES,
    MARK,
    PLAYLISTS,
    PROGRAMS,
    RATIO,
    ROOT,
    SAMPLES,
    SIZE,
    ORIGINS,
    TIME,
    WARM_UP_SECONDS,
    Column,
    does_work,
    folder_of,
    latest,
    left_out,
    lines_of_code,
    mean_of_means,
    measured_on,
    members,
    only_suite,
    plain,
    published,
    suite_mean,
    speedups,
    origin_of,
    written_in,
)
from highlight import highlighted

SITE = ROOT / "site"
REPOSITORY = "https://github.com/faun-lang/benchmarks"

# How a program's runs and builds are sampled, as bench.py takes them.
RUNS = (
    f"Median of {SAMPLES['run']} runs ({LONG_SAMPLES['run']} if over 1 s), after "
    f"{WARM_UP_SECONDS} s of unrecorded runs."
)
BUILDS = (
    f"Median of {SAMPLES['compile']} builds, or one where it took over 1 s, "
    f"after {BUILD_WARM_UP_SECONDS} s of unrecorded builds, at least one."
)

# What the site can show: its name, exactly what is measured and how its
# samples are reduced, the units it can be in, and where an entry keeps it.
# Checked against bench.py and tools/measure.c.
METRICS = [
    (
        "time",
        "Run time",
        "Wall-clock time from exec to exit, pinned to one CPU. " + RUNS,
        TIME,
        ("run", "wall_ns"),
    ),
    (
        "memory",
        "Run memory",
        "Peak resident memory (VmHWM) of the program's own process at exit, "
        "children not counted. " + RUNS,
        SIZE,
        ("run", "rss_bytes"),
    ),
    (
        "compile-time",
        "Build time",
        "Wall-clock time of the build command, compile and link, from scratch on "
        "all cores, the source given a unique comment so no cache answers. " + BUILDS,
        TIME,
        ("compile", "wall_ns"),
    ),
    (
        "binary",
        "Binary size",
        "Bytes of the stripped executable; shared libraries it loads, such as "
        "libc for C and Rust, are not counted.",
        SIZE,
        ("binary_bytes",),
    ),
    (
        "lines",
        "Source lines",
        "Lines of the source file that hold something besides whitespace and comments, "
        "Faun's package block and expect tests left out, as Go's go.mod and tests are.",
        COUNT[:1],
        ("source_lines",),
    ),
    (
        "source",
        "Gzipped source",
        "Bytes of the source, comments and Faun's package block and expect tests "
        "removed and whitespace collapsed, after gzip level 1, as the benchmarks "
        "game counts it.",
        SIZE[:1],
        ("source_bytes",),
    ),
    (
        "instructions",
        "Instructions",
        "Instructions retired in user space (perf counter), threads and children "
        "included. " + RUNS,
        COUNT,
        ("run", "instructions"),
    ),
]


def instructions_per_cycle(sample):
    """How many instructions a sample ran in each cycle, worked out from the
    two counts it keeps."""
    if sample.get("instructions") is None or not sample.get("cycles"):
        return None
    return sample["instructions"] / sample["cycles"]


# What a program's page shows below the measures above: more of how each
# program ran, from counts the kernel keeps the same way for every language.
DETAILS = [
    (
        "user-time",
        "User time",
        "CPU time in user mode (rusage) of the program and the child processes it "
        "waited for. " + RUNS,
        TIME,
        ("run", "user_ns"),
    ),
    (
        "system-time",
        "System time",
        "CPU time the kernel spent on the program's behalf (rusage), such as mapping "
        "the memory it asks for, children included. " + RUNS,
        TIME,
        ("run", "system_ns"),
    ),
    (
        "minor-faults",
        "Minor page faults",
        "Page faults served without the disk (rusage): a page already in memory, or "
        "a new zeroed one. " + RUNS,
        COUNT,
        ("run", "minor_faults"),
    ),
    (
        "major-faults",
        "Major page faults",
        "Page faults that waited for the disk (rusage). " + RUNS,
        COUNT,
        ("run", "major_faults"),
    ),
    (
        "cycles",
        "Cycles",
        "CPU cycles in user space (perf counter), threads and child processes "
        "included. " + RUNS,
        COUNT,
        ("run", "cycles"),
    ),
    (
        "ipc",
        "Instructions per cycle",
        "Instructions over cycles, from each run's two counts. Higher means the "
        "core was kept busier, not that the program is faster.",
        RATIO,
        ("run", instructions_per_cycle),
    ),
    (
        "branch-misses",
        "Branch misses",
        "Mispredicted branches in user space (perf counter). " + RUNS,
        COUNT,
        ("run", "branch_misses"),
    ),
    (
        "l1d-misses",
        "L1 data misses",
        "Level-1 data cache read misses (perf counter). " + RUNS,
        COUNT,
        ("run", "l1d_misses"),
    ),
    (
        "llc-misses",
        "Last-level cache misses",
        "Last-level cache misses (perf counter). " + RUNS,
        COUNT,
        ("run", "llc_misses"),
    ),
]


def samples_of(entry, where):
    """Every sample an entry has of a metric, or its one value. A metric is
    a sample's field, or worked out from the sample."""
    if len(where) == 1:
        # Runs from before a measure was kept have none of it.
        return [] if entry.get(where[0]) is None else [entry[where[0]]]
    kind, metric = where
    of = metric if callable(metric) else (lambda sample: sample.get(metric))
    return [
        value for sample in entry.get(kind, []) if (value := of(sample)) is not None
    ]


def times(ratio):
    """A multiple to read: two figures, or a third to tell it from one."""
    if ratio < 0.0095:
        # A fraction to two figures, where hundredths would show nothing.
        inverse = 1 / ratio
        return f"1/{round(inverse, 2 - len(str(int(inverse)))):,.0f}×"
    if ratio < 1.095:
        return f"{ratio:.2f}×"
    return f"{ratio:.1f}×" if ratio < 10 else f"{ratio:,.0f}×"


# Where a multiple of the baseline's starts each step of shading, away from
# it either way: a quarter again, twice, four times.
SHADES = (1.25, 2, 4)


def shade(ratio):
    """A cell's shading for its multiple of the baseline's: "b" for better or
    "w" for worse, and how far, from 1 to 3; none within a quarter of it."""
    if not ratio:
        return ""
    away = max(ratio, 1 / ratio)
    step = sum(away >= at for at in SHADES)
    return f"{'b' if ratio < 1 else 'w'}{step}" if step else ""


def against(value, base):
    """A figure as a multiple of the baseline's, where both are known and the
    baseline's is more than none."""
    return value / base if value is not None and base else None


# Bars are drawn on a log scale once the largest value is this many times the
# least, so that the shortest bars still show. Below it a bar's length is its
# value, which reads more plainly.
LOG_FROM = 20


def scale(values):
    """Where a value falls along a bar, from 0 to 100, and whether that is a
    log scale. On a log scale the least value's bar is still half the way to
    the next doubling, so that it shows."""
    known = [value for value in values if value]
    least, most = min(known, default=1), max(known, default=1)
    if most < LOG_FROM * least:
        return (lambda value: round(100 * value / most, 2)), False
    start = least / 2
    span = math.log(most / start)
    # A count can be none at all, which has no bar.
    return (
        lambda value: round(100 * math.log(value / start) / span, 2) if value else 0
    ), True


def rows(found, higher=False, among=None):
    """Languages from the best value to the worst, the least first unless
    `higher` is better, each as a multiple of the least where less is better,
    and as a share of the most for its bar, or of the most `among` values
    drawn on the same scale."""
    least = min(found.values(), default=0)
    at, _ = scale(found.values() if among is None else among)
    return [
        {
            "language": language,
            "name": LANGUAGES[language]["name"],
            "times": times(value / least) if 0 < least < value and not higher else "",
            "width": at(value),
        }
        for language, value in sorted(
            found.items(), key=lambda item: item[1], reverse=higher
        )
    ]


def cells(ratios, languages, gone=()):
    """A row of the benchmarks' table: a cell a language, in a fixed order,
    each written as the summary writes it, and those in `gone`, which the
    means leave out, marked."""
    best = min(ratios.values())
    return [
        {
            "language": language,
            "text": "-"
            if (ratio := ratios.get(language)) is None
            else times(ratio) + (MARK if language in gone else ""),
            "value": ratio,
            "best": ratio == best,
            "shade": shade(ratio),
        }
        | (
            {"tip": LEFT_OUT_NOTE.removeprefix(MARK).strip()}
            if language in gone
            else {}
        )
        for language in languages
    ]


def ratios_of(metric, entries):
    """Each language's median of a metric as a multiple of the baseline's, for
    a program that does work and has been measured."""
    medians = {}
    for language, entry in entries.items():
        if found := samples_of(entry, metric[4]):
            medians[language] = statistics.median(found)
    base = medians.get(BASELINE)
    return (
        {language: median / base for language, median in medians.items()}
        if base
        else {}
    )


def in_one_suite(language):
    """Whether a language is in one suite alone, so that its mean across
    suites is that suite's, and its name is starred."""
    return only_suite(language) is not None


def table(columns, groups, corner="", heading=1.0, tip="", note=""):
    """A table as every page draws it: a heading for each column, and groups
    of rows, each group with a heading row of its own where it has a name.
    Its columns sort, within each group. `tip` is what its corner says, and
    `note` what the note under it says."""
    found = {
        "corner": corner,
        "corner_tip": tip,
        "columns": columns,
        "groups": groups,
        "note": note,
    }
    return found | widths(columns, groups, corner, heading)


# How many characters of figures and headings fit across the page beside
# one another, a little under what a wide screen gives, since faces differ.
ACROSS_CH = 64


def chars(text):
    """How wide `text` is in widths of a digit, the unit of CSS's `ch`:
    punctuation narrower, the multiplication sign wider."""
    return sum(0.5 if c in ".,/:' " else 1.3 if c == "×" else 1 for c in text)


def widths(columns, groups, corner, heading=1.0):
    """How wide, in digits, a table's name column and each of its figure
    columns must be: the names as long as the longest, a group's name in bold
    among them unless it spans the row, and the figures all one width, as wide
    as the widest figure or heading. A heading is its full word where every
    column fits across the page at that width, and its short one otherwise,
    always on a narrow screen. `heading` is the headings' size against the
    figures'."""
    names = [chars(corner)]
    figures = []
    for group in groups:
        rows = list(group["rows"])
        if group.get("name") and group.get("cells"):
            rows.append(group | {"bold": True})
        for row in rows:
            note = row.get("note", "")
            name = chars(row["name"]) + (chars(note) + 1 if note else 0)
            name += 2 if row.get("star") else 0
            name += 2 if row.get("tuned") else 0
            names.append(name * (1.1 if row.get("bold") else 1))
            figures += [chars(cell["text"]) * 1.05 for cell in row["cells"]]
    # A heading's note, its unit or version, is set at 0.8 of its size.
    notes = [chars(column["note"]) * heading * 0.8 for column in columns]
    wide = [chars(column["label"]) * heading for column in columns]
    narrow = [
        chars(column.get("short", column["label"])) * heading for column in columns
    ]
    name = max(names)
    cell = max(figures + notes + wide, default=4)
    short = max(figures + notes + narrow, default=4)
    fits = name + len(columns) * (cell + 1) <= ACROSS_CH
    return {
        "name_ch": round(name, 1),
        "cell_ch": round(cell if fits else short, 1),
        "narrow_ch": round(short, 1),
        "short": not fits,
    }


# A column heading's word on a narrow screen, where the full one would not fit
# on one line; its tip still names it in full. Build memory is measured and
# kept in the results, but not shown.
NARROW = {
    "Run time": "Time",
    "Memory": "Mem",
    "Build time": "Bld",
    "Binary": "Bin",
    "Source": "Src",
    "Instructions": "Instr",
    "User time": "User",
    "System time": "Sys",
    "Minor faults": "Minor",
    "Major faults": "Major",
    "Branch misses": "Branch",
    "L1d misses": "L1d",
    "LLC misses": "LLC",
}


def column(label, note="", tip=""):
    found = {"label": label, "note": note, "tip": tip}
    word, _, unit = label.partition(" (")
    if word in NARROW:
        # Its unit after it, without brackets, as "Time s".
        found["short"] = NARROW[word] + (f" {unit.removesuffix(')')}" if unit else "")
    return found


# Each language's compiler, as the newest run names it, for the tip on its
# column. data() fills it in.
VERSIONS = {}


def alone_note(language):
    """What the star on a language in one suite alone says, or nothing."""
    suite = only_suite(language)
    if not suite:
        return ""
    return (
        f"{LANGUAGES[language]['name']} is in {ORIGINS[suite]['name']} only, so its "
        "figure across suites is that suite's."
    )


def language_columns(languages, across):
    """A column a language, its name's bracketed part, as in "C (expert)", on
    a line of its own below the rest, so that a narrow column breaks it there
    and nowhere else."""
    found = []
    for language in languages:
        name, _, rest = LANGUAGES[language]["name"].partition(" (")
        found.append(
            column(name, rest.removesuffix(")"), VERSIONS.get(language, ""))
            | {"star": alone_note(language) if across else ""}
        )
    return found


def multiples_table(shown, languages, programs, across, corner="Suite"):
    """An overview's groups as a table, a column a language: with `programs`
    a group's mean heads a row for each of its programs, and without, a row
    is a group's mean."""
    if programs:
        groups = [
            {
                "name": group["name"],
                "page": group.get("page"),
                "tip": group.get("tip", ""),
                "cells": group["cells"],
                "rows": [
                    {"name": row["title"], "page": row["page"], "cells": row["cells"]}
                    for row in group["rows"]
                ],
            }
            for group in shown
        ]
        corner = "Program"
    else:
        groups = [
            {
                "rows": [
                    {
                        "name": group["name"],
                        "page": group.get("page"),
                        "tip": group.get("tip", ""),
                        "cells": group["cells"],
                    }
                    for group in shown
                ]
            }
        ]
    marked = any(
        cell["text"].endswith(MARK)
        for group in shown
        for row in group["rows"]
        for cell in row["cells"]
    )
    return table(
        language_columns(languages, across),
        groups,
        corner,
        note=LEFT_OUT_NOTE if marked else "",
    )


def seconds(ns):
    found = ns / 1e9
    if found < 10:
        return f"{found:.2f}"
    return f"{found:.1f}" if found < 100 else f"{found:,.0f}"


def megabytes(size):
    found = size / 1e6
    return f"{found:.1f}" if found < 10 else f"{found:,.0f}"


def kilobytes(size):
    return f"{size / 1e3:,.0f}"


def whole(count):
    return f"{count:,.0f}"


# A program's table, as the benchmarks game's: a column for each of these
# medians, headed with its unit and explained.
MEASURES = [
    ("time", "Time", "s", "seconds to run, from start to exit", seconds),
    ("memory", "Memory", "MB", "peak memory while running, in megabytes", megabytes),
    ("source", "Source", "B", "bytes of gzipped source, without comments", whole),
    ("compile-time", "Build", "s", "seconds to compile and link", seconds),
    ("binary", "Binary", "kB", "size of the stripped program, in kilobytes", kilobytes),
]
BY_ID = {metric[0]: metric for metric in METRICS}
# Each metric's name in the choice of measure.
SHORT = {
    "time": "Run time",
    "memory": "Memory",
    "compile-time": "Build time",
    "binary": "Binary",
    "lines": "Lines",
    "source": "Source",
    "instructions": "Instructions",
}


def medians(entry):
    """An entry's median of each of MEASURES that it has."""
    found = {}
    for name, *_ in MEASURES:
        if samples := samples_of(entry, BY_ID[name][4]):
            found[name] = statistics.median(samples)
    return found


def measure_cells(found, base, best, gone=False):
    """The cells of a program's row: its time as a multiple of the baseline's,
    then each median, the best in each column bold. `base` is the baseline's
    medians on the same program, which each figure is shaded against, but
    the time, whose multiple is the first cell, marked where the means leave
    it out, `gone`."""
    ratio = found["time"] / base["time"] if base.get("time") else None
    cells = [
        {
            "text": "-" if ratio is None else times(ratio) + (MARK if gone else ""),
            "value": ratio,
            "best": found["time"] == best.get("time"),
            "shade": shade(ratio),
        }
        | ({"tip": LEFT_OUT_NOTE.removeprefix(MARK).strip()} if gone else {})
    ]
    for name, _, _, _, write in MEASURES:
        value = found.get(name)
        cells.append(
            {
                "text": "-" if value is None else write(value),
                "value": value,
                "best": value is not None and value == best.get(name),
                "shade": ""
                if name == "time"
                else shade(against(value, base.get(name))),
            }
        )
    return cells


def measure_columns():
    base = LANGUAGES[BASELINE]["name"]
    tip = f"This language's median run time over {base}'s median, on this program."
    return [column("×", f"{base}'s time", tip)] + [
        column(label, unit, BY_ID[name][2]) for name, label, unit, _, _ in MEASURES
    ]


# The front page's table: a column for each of these measures, so headed.
SUMMARY = {
    "time": "Run time",
    "memory": "Memory",
    "compile-time": "Build time",
    "binary": "Binary",
    "source": "Source",
    "instructions": "Instructions",
}


# A program's tables: a column for each of these, its unit in its heading.
# The first has what the front page sums up, the second more of how each
# program ran, from counts the kernel keeps the same way for every language.
FIGURES = list(SUMMARY)
RAN = [metric[0] for metric in DETAILS]
EVERY = {metric[0]: metric for metric in METRICS + DETAILS}
LABELS = SUMMARY | {
    "user-time": "User time",
    "system-time": "System time",
    "minor-faults": "Minor faults",
    "major-faults": "Major faults",
    "cycles": "Cycles",
    "ipc": "IPC",
    "branch-misses": "Branch misses",
    "l1d-misses": "L1d misses",
    "llc-misses": "LLC misses",
}


def samples_by(entries):
    """Each language's samples of every metric, the languages with a run time
    alone, the fastest first."""
    found = {
        language: {name: sorted(samples_of(entry, EVERY[name][4])) for name in EVERY}
        for language, entry in entries.items()
    }
    found = {language: got for language, got in found.items() if got["time"]}
    return dict(
        sorted(found.items(), key=lambda item: statistics.median(item[1]["time"]))
    )


# The units of a program's figures, fixed so that every program's table
# reads alike; a count's is chosen for its values.
UNITS = {
    "time": ("s", 1e9),
    "memory": ("MB", 1e6),
    "compile-time": ("s", 1e9),
    "binary": ("kB", 1e3),
    "source": ("B", 1),
}


class Fixed(Column):
    """Values in one fixed unit, each to three figures, or whole where it has
    more before the point."""

    def __init__(self, unit, scale):
        self.unit, self.scale = unit, scale

    def write(self, value):
        if value is None:
            return "-"
        found = value / self.scale
        if found == 0:
            return "0"
        decimals = max(0, 2 - math.floor(math.log10(abs(found))))
        return f"{found:,.{decimals}f}"


def figure_column(name, values):
    """How a column writes its values, and its heading with their unit."""
    written = Fixed(*UNITS[name]) if name in UNITS else Column(EVERY[name][3], values)
    return written, column(written.headed(LABELS[name]), tip=EVERY[name][2])


def program_table(entries):
    """A program's languages, the fastest first, tuned versions among them,
    with the median of each measure in its unit, the best in each column bold.
    A figure's tip gives it as a multiple of the baseline's, and a run time
    the range of its runs."""
    found = samples_by(entries)
    medians = {
        language: {
            name: statistics.median(got[name]) if got[name] else None
            for name in FIGURES
        }
        for language, got in found.items()
    }
    base_name = LANGUAGES[BASELINE]["name"]
    base = medians.get(BASELINE, {})
    gone = left_out(entries)
    columns, rows_shown = (
        [],
        [version_row(language) | {"cells": []} for language in found],
    )
    for name in FIGURES:
        values = [got[name] for got in medians.values()]
        if all(value is None for value in values):
            continue
        written, heading = figure_column(name, values)
        columns.append(heading)
        best = min(value for value in values if value is not None)
        for row, language in zip(rows_shown, found):
            value = medians[language][name]
            tip = []
            if value is not None and base.get(name) and language != BASELINE:
                tip.append(f"{times(value / base[name])} {base_name}'s")
            runs = found[language][name]
            if name == "time" and len(runs) > 1:
                tip.append(
                    f"{len(runs)} runs, {written.write(runs[0])} to "
                    f"{written.write(runs[-1])} {written.unit}"
                )
            marked = name == "time" and language in gone
            if marked:
                tip.append(LEFT_OUT_NOTE.removeprefix(MARK).strip())
            row["cells"].append(
                {
                    "text": written.write(value) + (MARK if marked else ""),
                    "value": value,
                    "best": value is not None and value == best,
                    "shade": shade(against(value, base.get(name))),
                    "tip": " · ".join(tip),
                }
            )
    return table(
        columns,
        [{"rows": rows_shown}],
        "Language",
        tip=f"A figure's tip gives it as a multiple of {base_name}'s, and a run "
        "time the range of its runs.",
        note=LEFT_OUT_NOTE if gone else "",
    )


def ran_table(entries):
    """How each language's program ran, in the order of its table: how many
    runs, how far apart they were, and the median of each count the kernel
    keeps. A count that is none for every language is left out, as where none
    waited for the disk."""
    found = samples_by(entries)
    if not found:
        return None
    rows_shown = [version_row(language) | {"cells": []} for language in found]
    runs = [got["time"] for got in found.values()]
    columns = [
        column("Runs", tip=RUNS),
        column(
            "Spread",
            tip="The slowest run's time less the fastest's, over the median: "
            "the range of what was seen, not a confidence interval.",
        ),
    ]
    for row, got in zip(rows_shown, runs):
        spread = (got[-1] - got[0]) / statistics.median(got)
        row["cells"] += [
            {"text": str(len(got)), "value": len(got)},
            {"text": f"{100 * spread:.1f}%", "value": spread},
        ]
    for name in RAN:
        values = [
            statistics.median(got[name]) if got[name] else None
            for got in found.values()
        ]
        if not any(values):
            continue
        written, heading = figure_column(name, values)
        columns.append(heading)
        for row, value in zip(rows_shown, values):
            row["cells"].append({"text": written.write(value), "value": value})
    return table(columns, [{"rows": rows_shown}], "Language")


def version_row(language):
    """A row's name for a language's version: a plain one by its language's
    name, linked to its page, and a tuned one marked so, linked to its plain
    one's."""
    spec = LANGUAGES[language]
    base = spec.get("tuned", language)
    return {
        "name": LANGUAGES[base]["name"],
        "note": spec["name"].removeprefix(LANGUAGES[base]["name"]).strip(),
        "page": f"languages/{base}.md",
        "tuned": not plain(language),
    }


def tuned_of(language):
    """A language's tuned versions, in order."""
    return [other for other, spec in LANGUAGES.items() if spec.get("tuned") == language]


def language_table(language, entries):
    """A language's programs, suite by suite, with every measure. A column's
    best is its least across the programs, which says little, so none is
    bold."""
    groups, marked = [], False
    for suite, config in ORIGINS.items():
        rows_shown = []
        for program in PROGRAMS:
            if origin_of(program) != suite or not does_work(program):
                continue
            got = medians(entries[program].get(language, {}))
            if "time" not in got:
                continue
            base = medians(entries[program].get(BASELINE, {}))
            gone = language in left_out(entries[program])
            marked |= gone
            rows_shown.append(
                {
                    "name": title_of(program),
                    "page": page_of(program),
                    "cells": measure_cells(got, base, {}, gone),
                }
            )
            for tuned in tuned_of(language):
                found = medians(entries[program].get(tuned, {}))
                if "time" in found:
                    rows_shown.append(
                        {
                            "name": title_of(program),
                            "note": version_row(tuned)["note"],
                            "tuned": True,
                            "page": page_of(program),
                            "cells": measure_cells(found, base, {}),
                        }
                    )
        if rows_shown:
            groups.append(
                {
                    "name": config["name"],
                    "page": f"{suite}/_index.md",
                    "rows": rows_shown,
                }
            )
    return table(
        measure_columns(), groups, "Program", note=LEFT_OUT_NOTE if marked else ""
    )


def spread(time, entries, languages):
    """Run time program by program, as a strip on a log scale: a row a
    language, in the summary's order, a dot for each program's multiple of
    the baseline's, and a tick at the language's mean across suites."""
    found = {language: [] for language in time["overall"]}
    programs = []
    for program in PROGRAMS:
        if not does_work(program):
            continue
        ratios = ratios_of(BY_ID["time"], entries[program])
        if not ratios:
            continue
        index = len(programs)
        programs.append(
            [
                title_of(program),
                ORIGINS[origin_of(program)]["name"],
                f"{origin_of(program)}/{program}/",
            ]
        )
        for language, ratio in ratios.items():
            if language in found:
                found[language].append((ratio, index))
    every = [ratio for got in found.values() for ratio, _ in got]
    if not every:
        return {"rows": [], "ticks": [], "programs": []}
    # A program far from the rest, as one whose work a compiler did once,
    # would squeeze every other dot together, so the scale stops at SPAN
    # either way and such a dot sits at its edge, marked.
    least, most = max(min(every), 1 / SPAN), min(max(every), SPAN)
    start, end = math.log(least) - 0.15, math.log(most) + 0.15

    def at(ratio):
        ratio = min(max(ratio, least), most)
        return round(100 * (math.log(ratio) - start) / (end - start), 2)

    # Gridlines at 1, 2 and 5 of each power of ten, labelled at the powers,
    # so that the labels stay apart on a phone.
    ticks = [
        {
            "at": at(ratio),
            "label": f"{ratio:g}×" if step == 1 else "",
            "one": ratio == 1,
        }
        for power in range(-4, 4)
        for step in (1, 2, 5)
        if least <= (ratio := step * 10.0**power) <= most or ratio == 1
    ]
    shown = []
    for row in time["summary"]:
        got = sorted(found[row["language"]])
        if not got:
            continue
        mean = time["overall"][row["language"]]
        shown.append(
            {
                "language": row["language"],
                "name": row["name"],
                "page": f"languages/{row['language']}.md",
                "star": alone_note(row["language"]),
                "value": times(mean),
                "mean": at(mean),
                "dots": [
                    {
                        "at": at(ratio),
                        "i": index,
                        "v": times(ratio),
                        "off": not least <= ratio <= most,
                    }
                    for ratio, index in got
                ],
                "range": f"{times(got[0][0])} to {times(got[-1][0])} over "
                f"{len(got)} programs",
            }
        )
    return {
        "rows": shown,
        "ticks": ticks,
        "programs": programs,
        "span": f"{SPAN}",
        "clipped": any(dot["off"] for row in shown for dot in row["dots"]),
    }


# How far from 1× the strip's scale reaches either way.
SPAN = 20

# How many of a language's best and worst programs its page lists.
RANKED = 5


def bar_rows(found, reach):
    """Rows of `(ratio, program)`, each with a bar from 1× towards its ratio
    on a log scale whose ends are `reach` from 1×: left of the middle for
    less than 1×, right for more."""
    shown = []
    for ratio, program in found:
        at = 50 + 50 * max(min(math.log(ratio) / reach, 1), -1)
        shown.append(
            {
                "name": title_of(program),
                "page": page_of(program),
                "suite": ORIGINS[origin_of(program)]["name"],
                "text": times(ratio),
                "left": round(min(at, 50), 2),
                "width": round(max(abs(at - 50), 0.5), 2),
                "less": ratio < 1,
            }
        )
    return shown


def reach_of(ratios):
    """How far from 1× a set of bars must reach, at least to 2× either way
    and at most to SPAN, a bar beyond which ends at the edge."""
    reach = max([abs(math.log(ratio)) for ratio in ratios] + [math.log(2)])
    return min(reach, math.log(SPAN))


def ranked(found):
    """A language's programs from `(ratio, program)`, a ratio being its time as
    a multiple of another's: the few it does best on and the few it does
    worst on, each half of them where it has few, and on how many it is the
    faster."""
    found = sorted(found)
    if not found:
        return None
    half = min(RANKED, (len(found) + 1) // 2)
    best, worst = found[:half], sorted(found[half:], reverse=True)[:RANKED]
    reach = reach_of(ratio for ratio, _ in best + worst)
    return {
        "best": bar_rows(best, reach),
        "worst": bar_rows(worst, reach),
        "count": len(found),
        "faster": sum(1 for ratio, _ in found if ratio < 1),
    }


def tuned_view(entries):
    """For each language with tuned versions, how many times faster each runs
    than the plain version, program by program, the most first, with the
    geometric mean."""
    found = speedups(entries)
    shown = []
    for language in LANGUAGES:
        for tuned, by_program in found.get(language, {}).items():
            listed = sorted(
                ((speedup, program) for program, speedup in by_program.items()),
                reverse=True,
            )
            mean = math.exp(statistics.fmean(math.log(r) for r, _ in listed))
            shown.append(
                {
                    "language": language,
                    "name": LANGUAGES[language]["name"],
                    "version": LANGUAGES[tuned]["name"],
                    "mean": times(mean),
                    "count": len(listed),
                    "faster": sum(1 for speedup, _ in listed if speedup > 1),
                    "rows": bar_rows(listed, reach_of(r for r, _ in listed)),
                }
            )
    return shown


def focus_mean(ratios):
    """A focus's mean of its programs' ratios: the mean of each suite's mean
    of those programs, so that a suite with many programs of one focus counts
    for no more than one with few, as across suites."""
    groups = {}
    for program, ratio in ratios.items():
        if does_work(program):
            groups.setdefault(origin_of(program), []).append(ratio)
    return mean_of_means(groups.values())


def overview(
    metric, entries, groups, languages, across=False, mean=suite_mean, corner="Suite"
):
    """One metric of some programs: a row each, in groups, each group's mean,
    and over them all the mean of the groups' means, so that a group with many
    programs counts for no more than one with few. A group is a suite, or a
    topic of one, and its mean is the suite's mean of its programs. Where the
    groups are suites, `across`, a language in one suite alone is marked,
    since its mean is that suite's. `mean` gives a group's mean of its
    programs' ratios, and `corner` names what a row of the groups' table is."""
    name, label, meaning, _, _ = metric
    shown, means = [], []
    for group, programs in groups:
        rows_shown, found = [], {}
        for program in programs:
            ratios = ratios_of(metric, entries[program]) if does_work(program) else {}
            if not ratios:
                continue
            gone = left_out(entries[program])
            for language, ratio in ratios.items():
                if language not in gone:
                    found.setdefault(language, {})[program] = ratio
            rows_shown.append(
                {
                    "program": program,
                    "title": title_of(program),
                    "page": page_of(program),
                    "cells": cells(ratios, languages, gone),
                }
            )
        if rows_shown:
            got = {language: mean(by) for language, by in found.items()}
            means.append(got)
            shown.append(group | {"cells": cells(got, languages), "rows": rows_shown})
    overall = {
        language: mean_of_means([[got[language]] for got in means if language in got])
        for language in languages
        if any(language in got for got in means)
    }
    _, summary_log = scale(overall.values())
    summary = rows(overall)
    for row in summary:
        # Its value is a multiple already.
        row["value"], row["times"] = times(overall[row["language"]]), ""
        row["alone"] = across and in_one_suite(row["language"])
    return {
        "id": name,
        "label": label,
        "short": SHORT[name],
        # Lines of source say less than the gzipped source, so the choice of
        # measure leaves them to each program's page.
        "tab": name != "lines",
        "meaning": meaning,
        "overall": overall,
        "baseline": LANGUAGES[BASELINE]["name"],
        "marked": across and any(in_one_suite(language) for language in overall),
        "summary": summary,
        "summary_log": summary_log,
        "groups": shown,
        "table": multiples_table(shown, languages, True, across),
        "suites": multiples_table(shown, languages, False, across, corner),
    }


def summary_tip(name):
    """What a column of the overall table measures, and how it is summed up."""
    base = LANGUAGES[BASELINE]["name"]
    return (
        f"{BY_ID[name][2]} Each program as a multiple of {base}'s, then the "
        "geometric mean within each suite, then across suites."
    )


def summary(overall, languages):
    """A row for each language, the fastest to run first, and a column for
    each measure of SUMMARY: the language's mean across suites, as a multiple
    of the baseline's, the best in each column marked."""
    found = {metric["id"]: metric for metric in overall if metric["id"] in SUMMARY}
    columns = [found[name] for name in SUMMARY if name in found]
    best = {
        metric["id"]: min(metric["overall"].values(), default=None)
        for metric in columns
    }
    measured = [language for language in languages if language in columns[0]["overall"]]
    measured.sort(key=lambda language: columns[0]["overall"][language])
    alone = {
        suite: [
            LANGUAGES[language]["name"]
            for language in measured
            if only_suite(language) == suite
        ]
        for suite in {only_suite(language) for language in measured} - {None}
    }
    rows_shown = [
        {
            "language": language,
            "name": LANGUAGES[language]["name"],
            "page": f"languages/{language}.md",
            "alone": in_one_suite(language),
            "star": alone_note(language),
            "cells": [
                {
                    "text": "-"
                    if (ratio := metric["overall"].get(language)) is None
                    else times(ratio),
                    "value": ratio,
                    "best": ratio is not None and ratio == best[metric["id"]],
                    "shade": shade(ratio),
                }
                for metric in columns
            ],
        }
        for language in measured
    ]
    return {
        "columns": [SUMMARY[metric["id"]] for metric in columns],
        "baseline": LANGUAGES[BASELINE]["name"],
        "alone": [
            {"suite": ORIGINS[suite]["name"], "languages": names}
            for suite, names in alone.items()
        ],
        "rows": rows_shown,
        "table": table(
            [
                column(SUMMARY[metric["id"]], tip=summary_tip(metric["id"]))
                for metric in columns
            ],
            [{"rows": rows_shown}],
            "Language",
            # The summary's headings are set smaller, as site.css says.
            heading=0.85,
        ),
    }


def title_of(program):
    heading = (folder_of(program) / "README.md").read_text().partition("\n")[0]
    return heading.removeprefix("# ")


def page_of(program):
    """The program's page, as Zola names it: under its origin's."""
    return f"{origin_of(program)}/{program}.md"


# What marks a comment as a license or copyright notice.
NOTICE = re.compile(
    r"copyright|permission is hereby granted|spdx-license-identifier"
    r"|redistribution and use|licensed under|^\W*the [\w ]{1,30} licen[cs]e\s*$",
    re.I | re.M,
)
# A notice's license, by words it uses, as the site names it.
LICENSES = [
    (r"SPDX-License-Identifier:\s*(\S+)", None),
    (r"MIT License|Permission is hereby granted, free of charge", "MIT license"),
    (r"Apache License", "Apache license"),
    (r"Redistribution and use", "BSD license"),
    (r"GNU (Lesser |Library )?General Public License", "GPL"),
]


def opening_comment(lines, comment):
    """How many of `lines` the comment at the very top of a file takes: a
    block from `/*` to `*/`, or a run of lines that each start a comment."""
    if lines and lines[0].lstrip().startswith("/*"):
        for at, line in enumerate(lines):
            if "*/" in line:
                return at + 1
        return 0
    count = 0
    while count < len(lines) and lines[count].startswith(comment):
        count += 1
    return count


def license_of(block):
    """The name of the license a notice gives, or "License"."""
    for pattern, name in LICENSES:
        if found := re.search(pattern, block, re.I):
            return name or f"{found[1]} license"
    return "License"


def shown_source(text, comment):
    """What the site shows of a source, and the lines and name of any license
    notice left out: the file without the comment it opens with, which says
    what the page has already said, and without a license or copyright
    notice at its top, just after that comment. A comment that credits an
    author, as the benchmarks game's do, stays, and so does one that is no
    notice. The file itself is unchanged."""
    lines = text.splitlines(keepends=True)
    at = 0 if "Benchmarks Game" in text else opening_comment(lines, comment)
    if at and lines[0].lstrip().startswith("/*"):
        # Only a run of line comments is the heading.
        at = 0
    found = None
    if at and NOTICE.search("".join(lines[:at])):
        found = (1, at)
    start = at
    while start < len(lines) and not lines[start].strip():
        start += 1
    count = opening_comment(lines[start:], comment)
    block = "".join(lines[start : start + count])
    if count and NOTICE.search(block):
        found = (found[0] if found else start + 1, start + count)
        at = start + count
    shown = "".join(lines[at:]).lstrip("\n")
    if not found:
        return shown, None
    block = "".join(lines[found[0] - 1 : found[1]])
    return shown, {"lines": found, "name": license_of(block)}


def source(program, language):
    spec = LANGUAGES[language]
    path = folder_of(program) / spec["source"]
    whole = path.read_text()
    text, found = shown_source(whole, spec["comment"])
    grammar = spec.get("grammar")
    url = f"{REPOSITORY}/blob/main/{path.relative_to(ROOT).as_posix()}"
    return {
        "language": language,
        "name": spec["name"],
        "tuned": not plain(language),
        # As the measure counts them, of the whole file.
        "lines": lines_of_code(whole, spec["comment"], spec.get("checks")),
        "url": url,
        "license": found
        and {
            "name": found["name"],
            "url": f"{url}#L{found['lines'][0]}-L{found['lines'][1]}",
        },
        "html": highlighted(text, grammar) if grammar else escape(text, quote=False),
    }


def cache(written):
    """The kernel's `1024K` as `1 MiB`."""
    kibibytes = int(written.rstrip("K"))
    return f"{kibibytes // 1024} MiB" if kibibytes >= 1024 else f"{kibibytes} KiB"


def target():
    """What every language builds for, as the baseline's build names it, and
    whether a compiler may fuse a multiply with an add."""
    build = LANGUAGES[BASELINE]["build"]
    march = next(
        (part.split("=", 1)[1] for part in build if part.startswith("-march=")), None
    )
    if not march:
        return None
    fused = "-ffp-contract=off" not in build
    return f"{march}, {'fused' if fused else 'no implicit'} multiply-add"


def measured_dates(results):
    """The days the shown measures were taken: one, or the first and last."""
    days = sorted(
        {entry.get("date", results["date"])[:10] for entry in results["programs"]}
    )
    if not days:
        return results["date"][:10]
    return days[0] if len(days) == 1 else f"{days[0]} to {days[-1]}"


def hardware(results):
    """The machine and compilers, leaving out what was not recorded."""
    machine = results["machine"]
    boost = {True: ", boost on", False: ", boost off"}.get(machine.get("boost"), "")
    caches = [
        f"{cache(machine[level])} {level.upper()}"
        for level in ("l2", "l3")
        if machine.get(level)
    ]
    facts = [
        ("CPU", machine["cpu"]),
        ("Cores", machine.get("cores") and f"{machine['cores']}"),
        ("Threads", f"{machine['threads']}"),
        ("Cache", ", ".join(caches)),
        ("Memory", machine.get("memory_gib") and f"{machine['memory_gib']} GiB usable"),
        ("System", machine.get("system")),
        ("Kernel", f"Linux {machine['kernel']}"),
        ("Clock", machine.get("governor") and f"{machine['governor']} governor{boost}"),
        ("Architecture", results.get("arch", "x86_64")),
        ("Target", target()),
        ("Measured", measured_dates(results)),
    ]
    facts += [
        (LANGUAGES[language]["name"], version)
        for language, version in results["versions"].items()
    ]
    return [{"name": name, "fact": fact} for name, fact in facts if fact]


def by_run_time(languages, entries, groups):
    """Languages in the summary's order, the fastest to run across suites
    first, so that every table's columns read as its rows do; a language yet
    to be run comes last."""
    time = next(metric for metric in METRICS if metric[0] == "time")
    overall = overview(time, entries, groups, languages, across=True)["overall"]
    return sorted(
        languages,
        key=lambda language: (language not in overall, overall.get(language, 0)),
    )


def data(results):
    # A program yet to be measured has no entries, and is shown all the same.
    entries = {program: {} for program in PROGRAMS}
    for entry in results["programs"]:
        if entry["program"] in entries:
            entries[entry["program"]][entry["language"]] = entry
    VERSIONS.clear()
    VERSIONS.update(results["versions"])
    # Only plain versions are in the figures across programs.
    languages = [
        language
        for language in LANGUAGES
        if language in results["versions"] and plain(language)
    ]
    # Every suite's programs as one group each, for the front page.
    front = [
        (
            {"name": ORIGINS[suite]["name"], "page": f"{suite}/_index.md"},
            [p for p in PROGRAMS if origin_of(p) == suite],
        )
        for suite in ORIGINS
    ]
    languages = by_run_time(languages, entries, front)
    suites = {}
    for suite, config in ORIGINS.items():
        programs = [program for program in PROGRAMS if origin_of(program) == suite]
        topics = {}
        for program in programs:
            topics.setdefault(PROGRAMS[program].get("topic"), []).append(program)
        found = [entry for program in programs for entry in entries[program].values()]
        shown = [language for language in languages if language in config["languages"]]
        suites[suite] = {
            "id": suite,
            "name": config["name"],
            "description": config["description"],
            "upstream": config.get("upstream"),
            "website": config.get("website"),
            # Where its code is: upstream's, or this repository's own folder.
            "source": config.get("upstream")
            or f"{REPOSITORY}/tree/main/origins/{suite}",
            "count": sum(1 for program in programs if does_work(program)),
            "languages": [
                {"id": language, "name": LANGUAGES[language]["name"]}
                for language in shown
            ],
            "runs": measured_on(found, results["versions"]),
            "topics": [
                {"name": topic, "id": slug(topic), "programs": found}
                for topic, found in topics.items()
                if topic
            ],
            "metrics": [
                overview(
                    metric,
                    entries,
                    [
                        ({"name": topic or config["name"]}, found)
                        for topic, found in topics.items()
                    ],
                    shown,
                )
                for metric in METRICS
            ],
        }
    playlists = {}
    for playlist, config in PLAYLISTS.items():
        found = members(config)
        groups = [
            (
                {"name": suites[suite]["name"], "page": f"{suite}/_index.md"},
                [p for p in found if origin_of(p) == suite],
            )
            for suite in ORIGINS
        ]
        playlists[playlist] = {
            "id": playlist,
            "name": config["name"],
            "description": config["description"],
            "metrics": [
                overview(metric, entries, groups, languages, across=True)
                for metric in METRICS
            ],
        }
    overall = [
        overview(metric, entries, front, languages, across=True) for metric in METRICS
    ]
    # The same, a row a focus, for the front page's other grouping.
    by_focus = [
        (
            {"name": config["name"], "tip": config["description"]},
            [p for p, spec in PROGRAMS.items() if spec["focus"] == focus],
        )
        for focus, config in FOCUSES.items()
    ]
    kinds = overview(
        BY_ID["time"],
        entries,
        by_focus,
        languages,
        across=True,
        mean=focus_mean,
        corner="Focus",
    )["suites"]
    versions = results["versions"]
    tuned = tuned_view(entries)
    language_pages = {
        language: {
            "id": language,
            "name": LANGUAGES[language]["name"],
            "version": versions.get(language),
            "figures": [
                {
                    "label": SUMMARY[metric["id"]],
                    "text": times(metric["overall"][language]),
                    "tip": summary_tip(metric["id"]),
                }
                for metric in overall
                if metric["id"] in SUMMARY and language in metric["overall"]
            ],
            "ranked": None
            if language == BASELINE
            else ranked(
                [
                    (ratio, program)
                    for program in PROGRAMS
                    if does_work(program)
                    and (
                        ratio := ratios_of(BY_ID["time"], entries[program]).get(
                            language
                        )
                    )
                ]
            ),
            "tuned": [view for view in tuned if view["language"] == language],
            "alone": ORIGINS[only_suite(language)]["name"]
            if only_suite(language)
            else None,
            "table": language_table(language, entries),
        }
        for language in languages
    }
    return {
        "repository": REPOSITORY,
        "date": results["date"][:10],
        "preview": not results["guarded"] or results["sizes"] != "full",
        "languages": [
            {
                "id": language,
                "name": LANGUAGES[language]["name"],
                "version": versions.get(language),
                "page": f"languages/{language}.md",
            }
            for language in languages
        ],
        "hardware": hardware(results),
        "suites": list(suites.values()),
        "playlists": list(playlists.values()),
        "metrics": overall,
        "summary": summary(overall, languages),
        "kinds": kinds,
        "spread": spread(overall[0], entries, languages),
        "language_pages": language_pages,
        "tuned": tuned,
        "programs": {
            program: {
                "title": title_of(program),
                "suite": suites[origin_of(program)]["name"],
                "suite_page": f"{origin_of(program)}/_index.md",
                "size": PROGRAMS[program].get(results["sizes"]),
                "tuned": any(
                    not plain(language) for language in written_in(program, LANGUAGES)
                ),
                "table": program_table(entries[program]),
                "ran": ran_table(entries[program]),
                "sources": [
                    source(program, language)
                    for language in written_in(program, LANGUAGES)
                ],
            }
            for program in PROGRAMS
        },
    }


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower())


def page(markdown, output, template, weight=0, extra=None):
    """A repository's Markdown file as a page of the site: its heading becomes
    the title, and its links to files lead to the repository."""
    heading, _, body = markdown.read_text().partition("\n")
    at = markdown.parent.relative_to(ROOT).as_posix()
    base = f"{REPOSITORY}/blob/main/" + ("" if at == "." else f"{at}/")
    # The methodology, and the list of suites, are pages of the site; other
    # files are on GitHub.
    body = body.replace("](METHODOLOGY.md", "](@/methodology.md")
    body = body.replace("](origins)", "](@/suites.md)")

    def target(link):
        """Where a relative link leads: a program's page, or the repository."""
        path, hash_, anchor = link.partition("#")
        found = (markdown.parent / path).resolve()
        if found.parent == ROOT / "programs" and found.name in PROGRAMS:
            return f"@/{page_of(found.name)}{hash_}{anchor}"
        return f"{base}{link}"

    body = re.sub(
        r"\]\((?!https?:|#|@/)([^)]+)\)", lambda m: f"]({target(m[1])})", body
    )
    body = re.sub(
        r"^(\[[^\]]+\]:\s*)(?!https?:|#|@/)(\S+)",
        lambda m: m[1] + target(m[2]),
        body,
        flags=re.M,
    )
    front = f"title = {json.dumps(heading.removeprefix('# '))}\n"
    front += f"template = {json.dumps(template)}\nweight = {weight}\n"
    front += "[extra]\n" + "".join(
        f"{key} = {json.dumps(value)}\n" for key, value in (extra or {}).items()
    )
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(f"+++\n{front}+++\n{body}")


def main():
    if len(sys.argv) > 1:
        runs = [json.loads(Path(path).read_text()) for path in sys.argv[1:]]
        results = latest(sorted(runs, key=lambda results: results["date"]))
    else:
        results = latest(published())
        if not results:
            raise SystemExit("results/ has nothing to show: run just bench first")
    shown = data(results)
    (SITE / "data.json").write_text(json.dumps(shown))

    content = SITE / "content"
    shutil.rmtree(content, ignore_errors=True)
    content.mkdir()
    (content / "_index.md").write_text('+++\nsort_by = "weight"\n+++\n')
    page(ROOT / "METHODOLOGY.md", content / "methodology.md", "methodology.html", 1001)
    (content / "tuned.md").write_text(
        '+++\ntitle = "Plain and tuned"\ntemplate = "tuned.html"\nweight = 1002\n+++\n'
    )
    (content / "suites.md").write_text(
        '+++\ntitle = "Suites"\ntemplate = "suites.html"\nweight = 1003\n+++\n'
    )
    for weight, suite in enumerate(ORIGINS):
        # A suite's README is its page, and each program's README is one below it.
        readme = ROOT / "origins" / suite / "README.md"
        index = content / suite / "_index.md"
        page(readme, index, "suite.html", weight, {"suite": suite})
        index.write_text(
            index.read_text().replace("weight =", 'sort_by = "weight"\nweight =', 1)
        )
    for weight, program in enumerate(PROGRAMS):
        readme = folder_of(program) / "README.md"
        page(
            readme,
            content / page_of(program),
            "program.html",
            weight,
            {"program": program},
        )
    (content / "languages").mkdir()
    (content / "languages" / "_index.md").write_text("+++\nrender = false\n+++\n")
    for weight, language in enumerate(shown["language_pages"].values()):
        (content / "languages" / f"{language['id']}.md").write_text(
            f'+++\ntitle = {json.dumps(language["name"])}\ntemplate = "language.html"\n'
            f'weight = {weight}\n[extra]\nlanguage = "{language["id"]}"\n+++\n'
        )
    (content / "playlists").mkdir()
    (content / "playlists" / "_index.md").write_text("+++\nrender = false\n+++\n")
    for weight, playlist in enumerate(shown["playlists"]):
        (content / "playlists" / f"{playlist['id']}.md").write_text(
            f'+++\ntitle = {json.dumps(playlist["name"])}\ntemplate = "playlist.html"\n'
            f"weight = {weight}\n[extra]\nplaylist = {weight}\n+++\n"
            f"{playlist['description']}\n"
        )


if __name__ == "__main__":
    main()
