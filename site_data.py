"""Give Zola what the results site shows, from the files that already hold it.

    site_data.py            the newest results in results/
    site_data.py RESULTS    the results given

Writes site/data.json, and a page in site/content for the main view, each
program and the methodology. None of it is committed."""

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
    COUNT,
    DRIFT,
    LANGUAGES,
    MARK,
    ORIGINS,
    PATTERNS,
    PROGRAMS,
    RATIO,
    ROOT,
    SIZE,
    TIME,
    Column,
    build_line,
    edited,
    folder_of,
    having,
    kept,
    latest,
    left_out,
    lines_of_code,
    origin_of,
    mean_range,
    programs_mean,
    published,
    too_small,
    written_in,
)
from highlight import highlighted

SITE = ROOT / "site"
REPOSITORY = "https://github.com/faun-lang/benchmarks"
BASE = LANGUAGES[BASELINE]["name"]

# What the site compares languages by: each measure's name, its column's
# heading, what it is, the units it can be in, and where an entry keeps it.
MEASURES = {
    "time": ("Run time", "Time", "From start to exit, on one CPU", TIME, "run.wall_ns"),
    "memory": (
        "Memory",
        "Memory",
        "Peak memory while running. The mean is of programs that hold enough to tell",
        SIZE,
        "run.rss_bytes",
    ),
    "build": (
        "Build time",
        "Build",
        "To compile and link, from scratch",
        TIME,
        "compile.wall_ns",
    ),
    "binary": (
        "Binary size",
        "Binary",
        "The program file, stripped of symbols and without shared libraries",
        SIZE,
        "binary_bytes",
    ),
    "source": (
        "Source size",
        "Source",
        "The code gzipped, without comments",
        SIZE,
        "source_bytes",
    ),
}

# How a program ran, on its page: what the kernel counts the same way for
# every language, to help explain the times.
RAN = [
    ("Instructions", "Run in user space", COUNT, "instructions"),
    ("Cycles", "In user space", COUNT, "cycles"),
    ("Per cycle", "Instructions over cycles, from each run's two counts", RATIO, "ipc"),
    ("User time", "In the program's own code", TIME, "user_ns"),
    ("System time", "In the kernel on its behalf", TIME, "system_ns"),
    ("Minor faults", "Pages mapped as first touched", COUNT, "minor_faults"),
    ("Major faults", "Pages waited for from the disk", COUNT, "major_faults"),
    ("Branch misses", "Branches guessed wrong", COUNT, "branch_misses"),
    ("L1d misses", "Reads that missed the first cache", COUNT, "l1d_misses"),
    ("LLC misses", "Reads that missed every cache", COUNT, "llc_misses"),
]

# Where a multiple of the baseline's starts each step of shading, away from
# it either way: a quarter again, twice, four times.
SHADES = (1.25, 2, 4)


def samples_of(entry, where):
    """Every sample an entry has of a measure, least first, or its one value.
    `where` is a field, or a kind of sample and its field."""
    kind, _, field = where.rpartition(".")
    if not kind:
        found = [entry.get(field)]
    elif field == "ipc":
        found = [instructions_per_cycle(sample) for sample in entry.get(kind, [])]
    else:
        found = [sample.get(field) for sample in entry.get(kind, [])]
    return sorted(value for value in found if value is not None)


def instructions_per_cycle(sample):
    if sample.get("instructions") is None or not sample.get("cycles"):
        return None
    return sample["instructions"] / sample["cycles"]


def spanned(entry, measure):
    """An entry's median of a measure with its least and greatest sample, or
    None where it has none."""
    found = samples_of(entry, MEASURES[measure][-1]) if entry else []
    return [statistics.median(found), found[0], found[-1]] if found else None


def close(measure, one, other):
    """Whether two spans of a measure, as `spanned` gives them, are too close
    to call: they overlap or, of times, their medians are no further apart
    than the machine may drift between one day's samples and another's."""
    if one[1] <= other[2] and other[1] <= one[2]:
        return True
    low, high = sorted((one[0], other[0]))
    return drifts(measure) and high < (1 + DRIFT) * low


def drifts(measure):
    """Whether a measure is a time, which the machine's state sways."""
    return MEASURES[measure][3] is TIME


# The page's script writes figures again as the view changes, in the same way
# as these: see `figures`, `written`, `shade` and `scale` in site/static/view.js.


def multiple(ratio):
    """A multiple of the baseline's, to hundredths; a fraction where those
    would show nothing."""
    if ratio is None:
        return "–"
    if ratio < 0.0095:
        return f"1/{1 / ratio:,.0f}"
    return f"{ratio:.2f}" if ratio < 9.995 else f"{ratio:,.0f}"


def written(value, units):
    """A figure to three digits, in the largest unit it has one of."""
    unit, size = next((unit for unit in reversed(units) if value >= unit[1]), units[0])
    found = value / size
    if size == 1:
        return f"{value:,.0f} {unit}"
    decimals = 0 if found >= 99.95 else 1 if found >= 9.995 else 2
    return f"{found:,.{decimals}f} {unit}"


def shade(ratio):
    """A cell's shading for its multiple of the baseline's: "b" for better or
    "w" for worse, and how far, from 1 to 3; none within a quarter of it."""
    if not ratio:
        return ""
    step = sum(max(ratio, 1 / ratio) >= at for at in SHADES)
    return f"{'b' if ratio < 1 else 'w'}{step}" if step else ""


# How much of a strip's width, in hundredths, each end gives to its outliers,
# and how many of the figures may be outliers there, as a fraction.
END, OUTLIERS = 9, 0.05


class Scale:
    """The strips' scale for some multiples of the baseline's: a log scale of
    nearly all of them, from `low` to `high`, with the few beyond squeezed
    into its ends. `within` are the ones that set how far the ends reach."""

    STEPS = [step * 10.0**power for power in range(-5, 5) for step in (1, 2, 3, 5)]

    def __init__(self, ratios, within):
        few = OUTLIERS * len(ratios)
        self.low = max(
            step
            for step in self.STEPS
            if step < 1 and sum(ratio < step for ratio in ratios) <= few
        )
        self.high = min(
            step
            for step in self.STEPS
            if step > 1 and sum(ratio > step for ratio in ratios) <= few
        )
        self.least, self.most = min([*within, self.low]), max([*within, self.high])
        self.left = END if any(ratio < self.low for ratio in ratios) else 0
        self.right = END if any(ratio > self.high for ratio in ratios) else 0

    def place(self, ratio):
        """How far along a multiple is, in hundredths of the width."""

        def along(start, end):
            whole = math.log(end / start)
            return min(1, max(0, math.log(ratio / start) / whole)) if whole else 0

        if ratio < self.low:
            at = self.left * along(self.least, self.low)
        elif ratio > self.high:
            at = 100 - self.right * along(self.most, self.high)
        else:
            middle = 100 - self.left - self.right
            at = self.left + middle * along(self.low, self.high)
        return round(at, 2)

    def ticks(self):
        return [step for step in self.STEPS if self.low <= step <= self.high]

    def labels(self):
        """What the axis says, and where: each tick, but at an end with
        outliers what they are beyond in place of the last."""
        ends = []
        if self.left:
            ends.append((self.left / 2, f"<{self.low:g}"))
        if self.right:
            ends.append((100 - self.right / 2, f">{self.high:g}"))
        return sorted(
            ends
            + [
                (self.place(tick), f"{tick:g}")
                for tick in self.ticks()
                if not (self.left and tick == self.low)
                and not (self.right and tick == self.high)
            ]
        )


def title_of(program):
    heading = (folder_of(program) / "README.md").read_text().partition("\n")[0]
    return heading.removeprefix("# ")


def ratios_of(measure, entries):
    """Each language's median as a multiple of the baseline's on each program:
    `{language: {program: ratio}}`."""
    found = {}
    for program, by_language in entries.items():
        base = spanned(by_language.get(BASELINE), measure)
        for language, entry in by_language.items():
            if base and base[0] and (got := spanned(entry, measure)):
                found.setdefault(language, {})[program] = got[0] / base[0]
    return found


def fastest_first(entries):
    """The languages, the least mean run time first, and any not measured
    last. Every table has them in this order."""
    means = {
        language: programs_mean(found)
        for language, found in kept(ratios_of("time", entries), entries).items()
    }
    return sorted(LANGUAGES, key=lambda language: means.get(language) or math.inf)


# The programs by who chose them, beside the kinds of work, and whether they
# are of an origin with an upstream.
OWNERS = [
    ("own", "Written here", "Programs this repo's author chose.", False),
    ("adapted", "From elsewhere", "Programs that follow another suite's.", True),
]


def view(entries, languages):
    """The main view as it is first drawn, run time against the baseline over
    every program, and the figures its script draws every other view from."""
    programs = sorted(PROGRAMS, key=lambda program: title_of(program).lower())
    ratios = {name: ratios_of(name, entries) for name in MEASURES}
    counted = {name: kept(found, entries) for name, found in ratios.items()}
    small = {program for program, found in entries.items() if too_small(found)}
    counted["memory"] = {
        language: {p: ratio for p, ratio in found.items() if p not in small}
        for language, found in counted["memory"].items()
    }
    gone = {program: left_out(found) for program, found in entries.items()}
    old = {
        program: {language for language, entry in found.items() if edited(entry)}
        for program, found in entries.items()
    }
    names = {language: LANGUAGES[language]["name"] for language in LANGUAGES}
    kinds = [
        {"id": "all", "name": "All programs", "description": "", "programs": programs}
    ] + [
        {"id": pattern, **config, "programs": having(pattern)}
        for pattern, config in PATTERNS.items()
    ]
    for kind, name, description, upstream in OWNERS:
        found = [
            p for p in programs if ("upstream" in ORIGINS[origin_of(p)]) == upstream
        ]
        kinds.append(
            {"id": kind, "name": name, "description": description, "programs": found}
        )

    def among(measure, language, programs):
        found = counted[measure].get(language, {})
        return {p: found[p] for p in programs if p in found}

    def mean(measure, language, programs):
        return programs_mean(among(measure, language, programs))

    def look(measure, language, programs):
        """How a mean is shown: shaded, and marked where a program in it has
        been edited since it was measured."""
        found = among(measure, language, programs)
        marked = any({language, BASELINE} & old[program] for program in found)
        return f"{shade(programs_mean(found))}{' old' if marked else ''}".strip()

    scale = Scale(
        [r for found in ratios["time"].values() for r in found.values()],
        [r for found in counted["time"].values() for r in found.values()],
    )

    def language_row(language):
        found = ratios["time"].get(language, {})
        overall = mean("time", language, programs)
        ends = mean_range(among("time", language, programs))
        low, high = (scale.place(end) for end in ends) if ends else (0, 0)
        return {
            "id": language,
            "name": names[language],
            "means": [
                {"id": name, "text": multiple(found), "class": found_look}
                for name in MEASURES
                for found, found_look in [
                    (mean(name, language, programs), look(name, language, programs))
                ]
            ],
            "dots": [
                {
                    "at": scale.place(found[program]) if program in found else None,
                    "class": " ".join(
                        name
                        for name, by_program in (("gone", gone), ("old", old))
                        if language in by_program[program]
                    ),
                }
                for program in programs
            ],
            "mean": scale.place(overall) if overall else None,
            "range": {"at": low, "width": high - low},
        }

    def program_cell(program, language):
        found = spanned(entries[program].get(language), "time")
        base = spanned(entries[program].get(BASELINE), "time")
        ratio = ratios["time"].get(language, {}).get(program)
        if language == BASELINE:
            text, shown = written(base[0], TIME) if base else "–", "base"
        elif ratio is None:
            text, shown = "–", "none"
        else:
            text = multiple(ratio) + (MARK if language in gone[program] else "")
            shown = "close" if close("time", found, base) else shade(ratio)
        if language != BASELINE and len(text) > 5:
            shown = f"{shown} long".strip()
        if language != BASELINE and {language, BASELINE} & old[program]:
            shown = f"{shown} old".strip()
        return {"language": language, "text": text, "class": shown}

    data = {
        "baseline": BASELINE,
        "shades": SHADES,
        "end": END,
        "outliers": OUTLIERS,
        "drift": DRIFT,
        "languages": [{"id": name, "name": names[name]} for name in languages],
        "measures": [
            {"id": name, "name": label, "units": units, "drifts": drifts(name)}
            for name, (label, _, _, units, _) in MEASURES.items()
        ],
        "kinds": [
            {key: kind[key] for key in kind if key != "programs"} for kind in kinds
        ],
        "programs": [
            {
                "title": title_of(program),
                "url": f"programs/{program}/",
                "kinds": [
                    kind["id"] for kind in kinds[1:] if program in kind["programs"]
                ],
                "small": program in small,
                "gone": [languages.index(language) for language in gone[program]],
                "old": [languages.index(language) for language in old[program]],
            }
            for program in programs
        ],
        # A program's median, least and greatest in each language, or null.
        "figures": {
            name: [
                [
                    spanned(entries[program].get(language), name)
                    for language in languages
                ]
                for program in programs
            ]
            for name in MEASURES
        },
    }
    return {
        "measures": [
            {"id": name, "heading": heading, "tip": tip}
            for name, (_, heading, tip, _, _) in MEASURES.items()
        ],
        "count": len(programs),
        "ends": {"left": scale.left, "right": scale.right},
        "ticks": [
            {"at": scale.place(tick), "one": tick == 1} for tick in scale.ticks()
        ],
        "labels": [{"at": at, "text": text} for at, text in scale.labels()],
        "languages": [language_row(language) for language in languages],
        "kinds": [
            {
                "id": kind["id"],
                "name": kind["name"],
                "description": kind["description"],
                "count": len(kind["programs"]),
                "cells": [
                    {
                        "language": language,
                        "text": multiple(
                            ratio := mean("time", language, kind["programs"])
                        ),
                        "class": "base"
                        if language == BASELINE
                        else look("time", language, kind["programs"]),
                    }
                    for language in languages
                ],
            }
            for kind in kinds
        ],
        "programs": [
            {
                "title": title_of(program),
                "page": f"programs/{program}.md",
                "base": written(base[0], TIME)
                if (base := spanned(entries[program].get(BASELINE), "time"))
                else "",
                "cells": [program_cell(program, language) for language in languages],
            }
            for program in programs
        ],
        # Inside a script, `</` could end it.
        "json": json.dumps(data, separators=(",", ":")).replace("</", "<\\/"),
    }


def program_rows(entries):
    """A program's table: a row a language, the fastest first, with the median
    of each measure and its multiple of the baseline's."""
    found = {
        language: {name: spanned(entry, name) for name in MEASURES}
        for language, entry in entries.items()
    }
    measured = sorted(
        (language for language in found if found[language]["time"]),
        key=lambda language: found[language]["time"][0],
    )
    base = found.get(BASELINE, {})
    gone = left_out(entries)
    rows = []
    for language in measured:
        cells = []
        for name, (*_, units, _) in MEASURES.items():
            got, own = found[language][name], base.get(name)
            if not got:
                cells.append({"text": "–", "times": "", "class": "none"})
                continue
            ratio = got[0] / own[0] if own and own[0] else None
            near = language != BASELINE and own and close(name, got, own)
            mark = MARK if name == "time" and language in gone else ""
            cells.append(
                {
                    "text": written(got[0], units),
                    "times": "" if ratio is None else multiple(ratio) + mark,
                    "class": "close" if near else shade(ratio),
                }
            )
        rows.append(
            {
                "name": LANGUAGES[language]["name"],
                "baseline": language == BASELINE,
                "edited": edited(entries[language]),
                "cells": cells,
            }
        )
    return rows


def ran_table(entries, languages):
    """How a program ran: a row for each count, a column a language. A count
    that is none in every language is left out, as where none waited for the
    disk."""
    measured = [
        language
        for language in languages
        if samples_of(entries.get(language, {}), "run.wall_ns")
    ]
    if not measured:
        return None
    times = [samples_of(entries[language], "run.wall_ns") for language in measured]
    rows = [
        {
            "name": "Runs",
            "tip": "How many were measured",
            "cells": [str(len(found)) for found in times],
        },
        {
            "name": "Spread",
            "tip": "The slowest run less the fastest, over the median",
            "cells": [
                f"{100 * (found[-1] - found[0]) / statistics.median(found):.1f}%"
                for found in times
            ],
        },
    ]
    for name, tip, units, field in RAN:
        values = [
            statistics.median(found)
            if (found := samples_of(entries[language], f"run.{field}"))
            else None
            for language in measured
        ]
        if any(values):
            column = Column(units, values)
            rows.append(
                {
                    "name": column.headed(name),
                    "tip": tip,
                    "cells": [column.write(value) for value in values],
                }
            )
    return {
        "languages": [LANGUAGES[language]["name"] for language in measured],
        "rows": rows,
    }


def shown_source(text, comment):
    """What the site shows of a source: the file without the run of line
    comments it opens with, which says what the page has already said."""
    lines = text.splitlines(keepends=True)
    at = 0
    while at < len(lines) and lines[at].startswith(comment):
        at += 1
    return "".join(lines[at:]).lstrip("\n")


def source(program, language):
    spec = LANGUAGES[language]
    path = folder_of(program) / spec["source"]
    whole = path.read_text()
    text = shown_source(whole, spec["comment"])
    grammar = spec.get("grammar")
    return {
        "name": spec["name"],
        "file": spec["source"],
        # As the measure counts them, of the whole file.
        "lines": lines_of_code(whole, spec["comment"], spec.get("checks")),
        "url": f"{REPOSITORY}/blob/main/{path.relative_to(ROOT).as_posix()}",
        "html": highlighted(text, grammar) if grammar else escape(text, quote=False),
    }


def origin_shown(origin):
    """Where a program comes from, and the license that puts it under: its
    origin's own, or this repo's."""
    config = ORIGINS[origin]
    own = f"origins/{origin}/LICENSE"
    license = own if (ROOT / own).exists() else "LICENSE"
    return {
        "name": config["name"],
        "about": config["description"],
        "url": config.get("upstream"),
        "license": config["license"],
        "license_url": f"{REPOSITORY}/blob/main/{license}",
    }


def cache(size):
    """The kernel's `1024K` as `1 MiB`."""
    kibibytes = int(size.rstrip("K"))
    return f"{kibibytes // 1024} MiB" if kibibytes >= 1024 else f"{kibibytes} KiB"


def measured_dates(results):
    """The days the shown measures were taken: one, or the first and last."""
    days = sorted(
        {entry.get("date", results["date"])[:10] for entry in results["programs"]}
    )
    if not days:
        return results["date"][:10]
    return days[0] if len(days) == 1 else f"{days[0]} to {days[-1]}"


def hardware(results):
    """The machine, leaving out what was not recorded."""
    machine = results["machine"]
    boost = {True: ", boost on", False: ", boost off"}.get(machine.get("boost"), "")
    caches = [
        f"{cache(machine[level])} {level.upper()}"
        for level in ("l2", "l3")
        if machine.get(level)
    ]
    cores = machine.get("cores")
    huge = {
        "always": "given to every program",
        "madvise": "given to programs that ask",
        "never": "off",
    }
    facts = [
        ("Measured", measured_dates(results)),
        ("CPU", machine["cpu"]),
        ("Cores", cores and f"{cores}, {machine['threads']} threads"),
        ("Cache", ", ".join(caches)),
        ("Memory", machine.get("memory_gib") and f"{machine['memory_gib']} GiB usable"),
        ("System", machine.get("system")),
        ("Kernel", f"Linux {machine['kernel']}, {results.get('arch', 'x86_64')}"),
        ("Clock", machine.get("governor") and f"{machine['governor']} governor{boost}"),
        ("Huge pages", huge.get(results.get("huge_pages"))),
    ]
    return [{"name": name, "fact": fact} for name, fact in facts if fact]


def data(results):
    # A program yet to be measured has no entries, and is shown all the same.
    entries = {program: {} for program in PROGRAMS}
    for entry in results["programs"]:
        if entry["program"] in entries:
            entries[entry["program"]][entry["language"]] = entry
    languages = fastest_first(entries)
    return {
        "repository": REPOSITORY,
        "baseline": BASE,
        "preview": not results["guarded"] or results["sizes"] != "full",
        "measured": measured_dates(results),
        "machine": results["machine"]["cpu"],
        "author": [spec["name"] for spec in LANGUAGES.values() if spec.get("author")],
        "hardware": hardware(results),
        "compilers": [
            {
                "name": LANGUAGES[language]["name"],
                "version": version,
                "build": build_line(language),
            }
            for language in LANGUAGES
            if (version := results["versions"].get(language))
        ],
        "view": view(entries, languages),
        "programs": {
            program: {
                "patterns": [
                    {"id": pattern, "name": PATTERNS[pattern]["name"]}
                    for pattern in PROGRAMS[program]["patterns"]
                ],
                "origin": origin_shown(origin_of(program)),
                "size": PROGRAMS[program].get(results["sizes"]),
                "rows": program_rows(entries[program]),
                "ran": ran_table(entries[program], languages),
                "sources": [
                    source(program, language)
                    for language in written_in(program, LANGUAGES)
                ],
            }
            for program in PROGRAMS
        },
    }


def page(markdown, output, template, extra=None):
    """A repository's Markdown file as a page of the site: its heading becomes
    the title, and its links to files lead to the repository."""
    heading, _, body = markdown.read_text().partition("\n")
    if template == "program.html":
        # Its first sentence says what it is, above the figures; the rest is
        # its specification.
        body = re.sub(
            r"(?<=\.)\s+(?=[A-Z])", "\n\n<!-- more -->\n\n", body.lstrip(), count=1
        )
    at = markdown.parent.relative_to(ROOT).as_posix()
    base = f"{REPOSITORY}/blob/main/" + ("" if at == "." else f"{at}/")

    def target(link):
        """Where a relative link leads: a page of the site, or the repository."""
        path, hash_, anchor = link.partition("#")
        found = (markdown.parent / path).resolve()
        if found == ROOT / "programs":
            return "@/_index.md"
        if found == ROOT / "METHODOLOGY.md":
            return f"@/methodology.md{hash_}{anchor}"
        if found.parent == ROOT / "programs" and found.name in PROGRAMS:
            return f"@/programs/{found.name}.md{hash_}{anchor}"
        return f"{base}{link}"

    body = re.sub(r"\]\((?!https?:|#)([^)]+)\)", lambda m: f"]({target(m[1])})", body)
    front = f"title = {json.dumps(heading.removeprefix('# '))}\n"
    front += f"template = {json.dumps(template)}\n[extra]\n"
    front += "".join(
        f"{key} = {json.dumps(value)}\n" for key, value in (extra or {}).items()
    )
    output.write_text(f"+++\n{front}+++\n{body}")


def main():
    if len(sys.argv) > 1:
        runs = [json.loads(Path(path).read_text()) for path in sys.argv[1:]]
        results = latest(sorted(runs, key=lambda results: results["date"]))
    else:
        results = latest(published())
        if not results:
            raise SystemExit("results/ has nothing to show: run just bench first")
    (SITE / "data.json").write_text(json.dumps(data(results)))

    content = SITE / "content"
    shutil.rmtree(content, ignore_errors=True)
    programs = content / "programs"
    programs.mkdir(parents=True)
    (content / "_index.md").write_text("+++\n+++\n")
    (programs / "_index.md").write_text("+++\nrender = false\n+++\n")
    page(ROOT / "METHODOLOGY.md", content / "methodology.md", "methodology.html")
    for program in PROGRAMS:
        page(
            folder_of(program) / "README.md",
            programs / f"{program}.md",
            "program.html",
            {"program": program},
        )


if __name__ == "__main__":
    main()
