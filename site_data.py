"""Give Zola what the results site shows, from the files that already hold it.

    site_data.py            the newest results in results/
    site_data.py RESULTS    the results given

Writes site/data.json, and a page in site/content for the tour, the overall
results, each suite, playlist and program, the methodology and the history.
None of it is committed."""

import json
import math
import re
import shutil
import statistics
import sys
from html import escape
from pathlib import Path

from bench import (
    COUNT,
    LANGUAGES,
    PLAYLISTS,
    PROGRAMS,
    ROOT,
    SIZE,
    SUITES,
    TIME,
    Column,
    does_work,
    folder_of,
    latest,
    lines_of_code,
    mean_of_means,
    members,
    published,
    suite_mean,
    suite_of,
    written_in,
)
from highlight import highlighted
from history_data import history

SITE = ROOT / "site"
REPOSITORY = "https://github.com/faun-lang/examples"

# The language set against each of the others.
FEATURED = "faun"

# The grammar that colours a source, by its file's extension. Goose has none.
GRAMMARS = {".c": "c", ".rs": "rust", ".go": "go", ".fn": "faun"}

# What is set under a program's source, of METRICS, by names short enough for
# the six to fit beside each other.
COSTS = {
    "time": "run time",
    "memory": "memory",
    "compile-time": "compile time",
    "binary": "binary",
    "lines": "lines",
    "source": "gzip",
}


# What the site can show: its name, what it means, the units it can be in, and
# where an entry keeps it.
METRICS = [
    ("time", "Run time", "Elapsed time.", TIME, ("run", "wall_ns")),
    ("memory", "Run memory", "Peak resident memory.", SIZE, ("run", "rss_bytes")),
    (
        "compile-time",
        "Compile time",
        "Elapsed time to build the program from source, linking included.",
        TIME,
        ("compile", "wall_ns"),
    ),
    (
        "compile-memory",
        "Compile memory",
        "Peak memory of the compiler and every process it starts.",
        SIZE,
        ("compile", "cgroup_bytes"),
    ),
    (
        "binary",
        "Binary size",
        "The stripped program. C and Rust also load the system's C library, which is "
        "not counted.",
        SIZE,
        ("binary_bytes",),
    ),
    (
        "lines",
        "Source lines",
        "Lines of source that are neither blank nor only a comment.",
        COUNT[:1],
        ("source_lines",),
    ),
    (
        "source",
        "Gzipped source",
        "The source without comments, compressed by gzip, as the benchmarks game does "
        "it. It stands for how long and intricate a program is.",
        SIZE[:1],
        ("source_bytes",),
    ),
    (
        "instructions",
        "Instructions",
        "Instructions run. They follow one language well over time, but they are not "
        "seconds.",
        COUNT,
        ("run", "instructions"),
    ),
]


def samples_of(entry, where):
    """Every sample an entry has of a metric, or its one value."""
    if len(where) == 1:
        # Runs from before a measure was kept have none of it.
        return [] if entry.get(where[0]) is None else [entry[where[0]]]
    kind, metric = where
    return [sample[metric] for sample in entry[kind] if sample[metric] is not None]


def times(ratio):
    """A multiple to read: two figures, or a third to tell it from one."""
    if ratio < 1.095:
        return f"{ratio:.2f}×"
    return f"{ratio:.1f}×" if ratio < 10 else f"{ratio:,.0f}×"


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
    return (lambda value: round(100 * math.log(value / start) / span, 2)), True


def rows(found):
    """Languages from the least value to the most, each as a multiple of the
    least, and as a share of the most for its bar."""
    least = min(found.values(), default=0)
    at, _ = scale(found.values())
    return [
        {
            "language": language,
            "name": LANGUAGES[language]["name"],
            "times": times(value / least) if value > least else "",
            "width": at(value),
        }
        for language, value in sorted(found.items(), key=lambda item: item[1])
    ]


def chart(metric, entries):
    """One metric of one example: each language's median, and its samples."""
    _, label, meaning, units, where = metric
    samples = {
        language: found
        for language, entry in entries.items()
        if (found := samples_of(entry, where))
    }
    if not samples:
        return None
    medians = {name: statistics.median(found) for name, found in samples.items()}
    # A bar ends at its median, so every sample bears on the scale.
    at, log = scale(sample for found in samples.values() for sample in found)
    column = Column(units, medians.values())
    shown = rows(medians)
    for row in shown:
        found, median = sorted(samples[row["language"]]), medians[row["language"]]
        places = [at(sample) for sample in found]
        row["value"] = column.write(median)
        row["median"] = at(median)
        # Sizes have one value, and no spread to draw.
        row["samples"] = places if len(places) > 1 else []
        row["highest"] = places[-1]
        row["range"] = f"{column.write(found[0])} to {column.write(found[-1])}"
    return {
        "label": column.headed(label),
        "meaning": meaning,
        "log": log,
        "rows": shown,
        "medians": medians,
    }


def cells(ratios, languages):
    """A row of the benchmarks' table: a cell a language, in a fixed order."""
    best = min(ratios.values())

    def multiple(ratio):
        if ratio is None:
            return "-"
        # One figure after the point, so that a column can be run down.
        return (
            "1×"
            if ratio == 1
            else f"{ratio:,.1f}×"
            if ratio < 100
            else f"{ratio:,.0f}×"
        )

    return [
        {
            "language": language,
            "times": multiple(ratios.get(language)),
            "best": ratios.get(language) == best,
        }
        for language in languages
    ]


def ratios_of(metric, entries):
    """Each language's median of a metric as a multiple of the least, for a
    program that does work and has been measured."""
    medians = {}
    for language, entry in entries.items():
        if found := samples_of(entry, metric[4]):
            medians[language] = statistics.median(found)
    least = min(medians.values(), default=0)
    return (
        {language: median / least for language, median in medians.items()}
        if least
        else {}
    )


def overview(metric, entries, groups, languages):
    """One metric of some programs: a row each, in groups, each group's mean,
    and over them all the mean of the groups' means, so that a group with many
    programs counts for no more than one with few. A group is a suite, or a
    topic of one, and its mean is the suite's mean of its programs."""
    name, label, meaning, _, _ = metric
    shown, means = [], []
    widest = 1
    for group, programs in groups:
        rows_shown, found = [], {}
        for program in programs:
            ratios = ratios_of(metric, entries[program]) if does_work(program) else {}
            if not ratios:
                continue
            for language, ratio in ratios.items():
                found.setdefault(language, {})[program] = ratio
            widest = max(widest, ratios.get(FEATURED, 1))
            rows_shown.append(
                {
                    "program": program,
                    "title": title_of(program),
                    "page": page_of(program),
                    "cells": cells(ratios, languages),
                    "featured": ratios.get(FEATURED, 0),
                }
            )
        if rows_shown:
            mean = {language: suite_mean(by) for language, by in found.items()}
            means.append(mean)
            shown.append(group | {"cells": cells(mean, languages), "rows": rows_shown})
    at, log = scale([1, widest])
    for group in shown:
        for row in group["rows"]:
            row["width"] = at(row.pop("featured"))
    overall = {
        language: mean_of_means(
            [[mean[language]] for mean in means if language in mean]
        )
        for language in languages
        if any(language in mean for mean in means)
    }
    summary = rows(overall)
    _, summary_log = scale(overall.values())
    for row in summary:
        # Its value is a multiple already.
        row["value"], row["times"] = times(overall[row["language"]]), ""
    return {
        "id": name,
        "label": label,
        "meaning": meaning,
        "summary": summary,
        "summary_log": summary_log,
        "groups": shown,
        "log": log,
    }


def title_of(program):
    heading = (folder_of(program) / "README.md").read_text().partition("\n")[0]
    return heading.removeprefix("# ")


def page_of(program):
    """The program's page, as Zola names it."""
    return f"{program}.md"


def without_heading(text, comment):
    """`text` without the comment it opens with, which says what the page has
    already said. One that credits an author stays."""
    if "Benchmarks Game" in text:
        return text
    lines = text.splitlines(keepends=True)
    start = 0
    while start < len(lines) and lines[start].startswith(comment):
        start += 1
    return "".join(lines[start:]).lstrip("\n")


def source(program, language):
    spec = LANGUAGES[language]
    path = folder_of(program) / spec["source"]
    text = without_heading(path.read_text(), spec["comment"])
    grammar = GRAMMARS.get(path.suffix)
    return {
        "language": language,
        "name": spec["name"],
        "lines": lines_of_code(path.read_text(), spec["comment"]),
        "url": f"{REPOSITORY}/blob/main/{path.relative_to(ROOT).as_posix()}",
        "html": highlighted(text, grammar) if grammar else escape(text, quote=False),
    }


def costs(entries, languages):
    """What each language's program takes: a row a language, the best of each
    column marked."""
    columns = []
    for name, _, meaning, units, where in METRICS:
        medians = {
            language: statistics.median(found)
            for language, entry in entries.items()
            if name in COSTS and (found := samples_of(entry, where))
        }
        if medians:
            column = Column(units, medians.values())
            columns.append((column, column.headed(COSTS[name]), meaning, medians))
    if not columns:
        return None
    return {
        "columns": [
            {"label": label, "meaning": meaning} for _, label, meaning, _ in columns
        ],
        "rows": [
            {
                "language": language,
                "name": LANGUAGES[language]["name"],
                "cells": [
                    {
                        "value": column.write(medians.get(language)),
                        "best": medians.get(language) == min(medians.values()),
                    }
                    for column, _, _, medians in columns
                ],
            }
            # The language the page is about comes first.
            for language in sorted(languages, key=lambda language: language != FEATURED)
        ],
    }


def cache(written):
    """The kernel's `1024K` as `1 MiB`."""
    kibibytes = int(written.rstrip("K"))
    return f"{kibibytes // 1024} MiB" if kibibytes >= 1024 else f"{kibibytes} KiB"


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
    ]
    facts += [
        (LANGUAGES[language]["name"], version)
        for language, version in results["versions"].items()
    ]
    return [{"name": name, "fact": fact} for name, fact in facts if fact]


def data(results):
    # A program yet to be measured has no entries, and is shown all the same.
    entries = {program: {} for program in PROGRAMS}
    for entry in results["programs"]:
        if entry["program"] in entries:
            entries[entry["program"]][entry["language"]] = entry
    languages = [language for language in LANGUAGES if language in results["versions"]]
    suites = {}
    for suite, config in SUITES.items():
        programs = [program for program in PROGRAMS if suite_of(program) == suite]
        topics = {}
        for program in programs:
            topics.setdefault(PROGRAMS[program].get("topic"), []).append(program)
        found = [entry for program in programs for entry in entries[program].values()]
        runs = sorted(
            {
                (entry["date"][:10], entry["faun"])
                for entry in found
                if entry.get("faun")
            }
        )
        shown = [language for language in config["languages"] if language in languages]
        suites[suite] = {
            "id": suite,
            "name": config["name"],
            "description": config["description"],
            "upstream": config.get("upstream"),
            "languages": [
                {"id": language, "name": LANGUAGES[language]["name"]}
                for language in shown
            ],
            "runs": [f"{date} with {faun}" for date, faun in runs],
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
                [p for p in found if suite_of(p) == suite],
            )
            for suite in SUITES
        ]
        playlists[playlist] = {
            "id": playlist,
            "name": config["name"],
            "description": config["description"],
            "metrics": [
                overview(metric, entries, groups, languages) for metric in METRICS
            ],
        }
    return {
        "repository": REPOSITORY,
        "date": results["date"][:10],
        "preview": not results["guarded"] or results["sizes"] != "full",
        "languages": [
            {"id": language, "name": LANGUAGES[language]["name"]}
            for language in languages
        ],
        "hardware": hardware(results),
        "history": history({program: title_of(program) for program in entries}),
        "suites": list(suites.values()),
        "playlists": list(playlists.values()),
        # Every suite's programs as one group each, for the overall page.
        "metrics": [
            overview(
                metric,
                entries,
                [
                    (
                        {"name": suites[suite]["name"], "page": f"{suite}/_index.md"},
                        [p for p in PROGRAMS if suite_of(p) == suite],
                    )
                    for suite in SUITES
                ],
                languages,
            )
            for metric in METRICS
        ],
        "programs": {
            program: {
                "title": title_of(program),
                "suite": suites[suite_of(program)]["name"],
                "suite_page": f"{suite_of(program)}/_index.md",
                "lead": lead(program),
                "search": " ".join(
                    [
                        program,
                        title_of(program),
                        PROGRAMS[program].get("topic", ""),
                        lead(program),
                    ]
                    + PROGRAMS[program].get("tags", [])
                ).lower(),
                "size": PROGRAMS[program].get(results["sizes"]),
                "charts": [
                    found
                    for metric in METRICS
                    if (found := chart(metric, entries[program]))
                ],
                "costs": costs(entries[program], written_in(program, languages)),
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


def lead(program):
    """The first paragraph of a program's README."""
    return (folder_of(program) / "README.md").read_text().split("\n\n")[1].strip()


def page(markdown, output, template, weight=0, extra=None):
    """A repository's Markdown file as a page of the site: its heading becomes
    the title, and its links to files lead to the repository."""
    heading, _, body = markdown.read_text().partition("\n")
    at = markdown.parent.relative_to(ROOT).as_posix()
    base = f"{REPOSITORY}/blob/main/" + ("" if at == "." else f"{at}/")
    body = re.sub(r"\]\((?!https?:|#)([^)]+)\)", rf"]({base}\1)", body)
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
    (content / "benchmarks.md").write_text(
        '+++\ntitle = "Benchmarks"\ntemplate = "benchmarks.html"\nweight = 1000\n+++\n'
    )
    (content / "history.md").write_text(
        '+++\ntitle = "History"\ntemplate = "history.html"\nweight = 1002\n+++\n'
    )
    page(ROOT / "METHODOLOGY.md", content / "methodology.md", "methodology.html", 1001)
    for weight, suite in enumerate(SUITES):
        # A suite's README is its page, and each program's README is one below it.
        readme = ROOT / "suites" / suite / "README.md"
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
