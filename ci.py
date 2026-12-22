"""Choose correctness checks for the checked-out merge or push."""

import json
import os
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

from bench import FASTA, LANGUAGES, PROGRAMS, ROOT, written_in


def affected(paths, old_nodes=None):
    """Keep exact program/language pairs even when several sources change."""
    sources = {spec["source"]: name for name, spec in LANGUAGES.items()}
    pairs = set()

    def add(program, languages=LANGUAGES):
        if program in PROGRAMS:
            pairs.update((program, lang) for lang in written_in(program, languages))

    for path in paths:
        if path.suffix == ".md" or path.parts[0] in ("results", "site", "origins"):
            continue
        if path == FASTA.relative_to(ROOT) or path == Path("inputs.py"):
            for program, spec in PROGRAMS.items():
                if spec.get("input") and (
                    path == Path("inputs.py") or spec["input"] == "fasta"
                ):
                    add(program)
        if path.parts[0] == "programs" and len(path.parts) >= 3:
            program = path.parts[1]
            if len(path.parts) == 3 and path.name in sources:
                add(program, [sources[path.name]])
            else:
                add(program)
        elif path == Path("flake.lock"):
            nodes = json.loads((ROOT / path).read_text())["nodes"]
            changed = {
                key
                for key in nodes.keys() | old_nodes.keys()
                if nodes.get(key) != old_nodes.get(key)
            }
            # Direct compiler inputs share their keys with languages.toml.
            # A shared dependency can affect every compiler.
            for program in PROGRAMS:
                add(program, changed if changed <= LANGUAGES.keys() else LANGUAGES)
        elif path == Path("languages.toml"):
            for program in PROGRAMS:
                add(program)
        elif path != Path("inputs.py"):
            # Exercise computation, generated stdin and a file passed by name.
            for program in ("n-body", "access-log", "error-handling"):
                add(program)
    return pairs


def main(base):
    def git(*args):
        return subprocess.check_output(["git", *args])

    # Include both sides of renames. Compare the PR merge tree to its base.
    diff = git("diff", "--no-renames", "--name-only", "-z", base, "HEAD")
    paths = {Path(os.fsdecode(name)) for name in diff.split(b"\0") if name}
    old = None
    if Path("flake.lock") in paths:
        old = json.loads(git("show", f"{base}:flake.lock"))["nodes"]
    by_program = defaultdict(list)
    for program, language in sorted(affected(paths, old)):
        by_program[program].append(language)
    # Batch identical selections so bench.py can build them in parallel.
    groups = defaultdict(list)
    for program, languages in by_program.items():
        groups[tuple(languages)].append(program)
    for languages, programs in groups.items():
        subprocess.run(
            [sys.executable, "bench.py", "check", *programs, *languages], check=True
        )


if __name__ == "__main__":
    main(sys.argv[1])
