import itertools
import json
import os
import re
import shutil
import subprocess
import tempfile
import unittest
import unittest.mock
from html import unescape
from pathlib import Path

import bench
import site_data
from bench import (
    LANGUAGES,
    PROGRAMS,
    ROOT,
    SIZE,
    ORIGINS,
    PATTERNS,
    TIME,
    Column,
    Progress,
    left_out,
    LIMITS,
    BUILD_WARM_UP_SECONDS,
    build_fingerprint,
    build_parts,
    digest,
    fingerprint,
    fingerprint_parts,
    needing,
    wanted,
    folder_of,
    computers,
    latest,
    lines_of_code,
    having,
    in_memory,
    named,
    programs_mean,
    selected,
    counted,
    stripped,
    origin_of,
    written_in,
)
from highlight import highlighted
from quiet import (
    busy_seconds,
    disturbed,
    huge_pages,
    huge_pages_refused,
    judged,
    machine_seconds,
)


class Stripped(unittest.TestCase):
    def test_c_like(self):
        source = 'a = "// kept"; // gone\n/* gone\n too */ b = \'"\'; // gone'
        self.assertEqual(stripped(source, "//"), 'a = "// kept"; b = \'"\';')

    def test_rust_lifetime_is_not_a_character(self):
        source = "fn f<'a>(x: &'a str) {} // gone"
        self.assertEqual(stripped(source, "//"), "fn f<'a>(x: &'a str) {}")

    def test_hash(self):
        source = 'a = "# kept ${f({x: "}#"})} #" # gone\nb = \'#\' # gone'
        self.assertEqual(
            stripped(source, "#"), 'a = "# kept ${f({x: "}#"})} #" b = \'#\''
        )

    def test_fauns_expect_tests_are_not_counted_as_source(self):
        source = (
            "f(x) -> x + 1\n"
            "expect f(1) == 2\n"
            "expect [\n  f(2),\n  f(3),\n] == [3, 4]\n"
            "expect f(4)\n    == 5\n"
            "g(x) -> (\n  expect x > 0\n  x * 2\n)\n"
            'expected = "expect ("\n'
        )
        found = counted(source, "#", "expect")
        self.assertEqual(
            found, 'f(x) -> x + 1\ng(x) -> (\n  x * 2\n)\nexpected = "expect ("\n'
        )
        self.assertEqual(lines_of_code(source, "#", "expect"), 5)
        self.assertEqual(LANGUAGES["faun"]["checks"], "expect")
        text = (ROOT / "programs/deriv/main.fn").read_text()
        self.assertNotIn("expect", stripped(text, "#", "expect"))

    def test_lines_leave_out_blanks_and_comments(self):
        c = '/* a header\n   comment */\n\nint a; // gone\n  // gone\nchar *b = "//";\n'
        self.assertEqual(lines_of_code(c, "//"), 2)
        hashed = "# gone\n\na = '#'\n    # gone\nb = \"#\" # gone\n"
        self.assertEqual(lines_of_code(hashed, "#"), 2)


class Quiet(unittest.TestCase):
    def test_busy_reads_each_cpus_run_time(self):
        schedstat = "version 16\ntimestamp 1\ncpu0 0 0 0 0 0 0 1000000000 5 1\n"
        schedstat += "cpu1 0 0 0 0 0 0 2000000000 5 1\ndomain0 ff 1 2 3\n"
        self.assertEqual(busy_seconds(schedstat), 3)
        self.assertEqual(busy_seconds(schedstat, {1}), 2)
        self.assertEqual(machine_seconds("usage_usec 2500000\nuser_usec 1\n"), 2.5)

    def test_work_no_cpu_has_counted_yet_may_be_on_the_core(self):
        def reading(machine, cpu0, cpu1):
            schedstat = f"cpu0 0 0 0 0 0 0 {cpu0} 0 0\ncpu1 0 0 0 0 0 0 {cpu1} 0 0\n"
            return f"usage_usec {machine}\n", schedstat

        before = reading(0, 0, 0)
        # A second of work on cpu1, the core, that it has counted already.
        _, core, noisy = judged(1, before, reading(1_000_000, 0, 10**9), {1})
        self.assertEqual((core, noisy), (1, True))
        # A second the machine counted and no CPU has yet, which may be the core's.
        _, core, noisy = judged(1, before, reading(1_000_000, 0, 0), {1})
        self.assertEqual((core, noisy), (1, True))
        # A second on cpu0 alone leaves the core quiet.
        machine, core, noisy = judged(1, before, reading(1_000_000, 10**9, 0), {1})
        self.assertEqual((machine, core, noisy), (1, 0, False))

    def test_disturbed(self):
        self.assertFalse(disturbed(10, machine=10, core=0.1))
        self.assertTrue(disturbed(10, machine=20, core=0.1))
        self.assertTrue(disturbed(10, machine=10, core=1))
        # Starting a short sample, and a tick, are not a disturbance.
        self.assertFalse(disturbed(0.01, machine=0.02, core=0.005))
        self.assertTrue(disturbed(0.01, machine=0.03, core=0.005))


class Resuming(unittest.TestCase):
    def test_samples_outlive_the_run(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "full.progress"
            Progress(path).add("key", "run", {"wall_ns": 1})
            self.assertEqual(Progress(path).of("key", "run"), [{"wall_ns": 1}])
            self.assertEqual(Progress(path).of("other", "run"), [])

    def test_a_program_with_every_sample_kept_is_not_built_again(self):
        sample = {"wall_ns": 1}
        built = {"compile": [sample] * 3, "binary_bytes": 9}
        with tempfile.TemporaryDirectory() as directory:
            progress = Progress(Path(directory) / "full.progress")
            progress.samples = {
                "built": built,
                "unsized": built | {"binary_bytes": None},
                "few": built | {"compile": [sample] * 2},
                "ran": {"run": [sample] * 5},
                "short": {"run": [sample] * 4},
            }
            self.assertTrue(progress.complete(("built", "ran")))
            self.assertFalse(progress.complete(("built", "short")))
            self.assertFalse(progress.complete(("unsized", "ran")))
            self.assertFalse(progress.complete(("few", "ran")))
            self.assertFalse(progress.complete(("new", "ran")))
            every = {
                "matmul": {"c": ("built", "ran"), "go": ("built", "ran")},
                "matmul": {"c": ("built", "ran"), "go": ("built", "short")},
                "sudoku": {"c": ("new", "ran")},
            }
            self.assertEqual(needing(every, progress), ["matmul", "sudoku"])

    def test_a_build_over_a_second_wants_one_sample_and_a_run_three(self):
        long = [{"wall_ns": 2e9}]
        self.assertEqual(wanted(long, "compile"), 1)
        self.assertEqual(wanted(long), 3)
        self.assertEqual(wanted([{"wall_ns": 1}], "compile"), 3)
        self.assertEqual(wanted([]), 5)

    def test_published_samples_keep_their_binary_size(self):
        entry = {
            "program": "matmul",
            "language": "c",
            "fingerprint": "ran",
            "build_fingerprint": "built",
            "compile": [{"wall_ns": 1}] * 5,
            "run": [{"wall_ns": 1}] * 5,
            "binary_bytes": 14_000,
        }
        with tempfile.TemporaryDirectory() as directory:
            folder = Path(directory)
            (folder / "1.json").write_text(
                json.dumps({"date": "2026-12-15", "programs": [entry]})
            )
            progress = Progress(folder / "full.progress")
            progress.take_published(folder)
            self.assertTrue(progress.complete(("built", "ran")))
            self.assertEqual(progress.samples["built"]["binary_bytes"], 14_000)
            self.assertNotIn("compile", progress.samples["ran"])

    def test_a_change_to_how_programs_run_keeps_their_builds(self):
        parts = fingerprint_parts("matmul", "c", "full", cpu=2)
        build = build_parts("matmul", "c", "full")
        self.assertEqual(parts["build"], build_fingerprint("matmul", "c", "full"))
        self.assertNotIn("cpu", build)
        self.assertEqual(build["warm-up"], BUILD_WARM_UP_SECONDS)
        before = fingerprint("matmul", "c", "full", 2)
        self.assertEqual(before, digest(parts))
        with unittest.mock.patch("bench.WARM_UP_SECONDS", 1.0):
            self.assertNotEqual(fingerprint("matmul", "c", "full", 2), before)
            self.assertEqual(build_fingerprint("matmul", "c", "full"), parts["build"])

    def test_fingerprint_tells_sizes_and_languages_apart(self):
        kinds = [("c", "full"), ("c", "check"), ("go", "full")]
        prints = {fingerprint("n-body", *kind, cpu=2) for kind in kinds}
        self.assertEqual(len(prints), 3)

    def test_a_program_whose_output_is_not_text_has_a_fingerprint(self):
        self.assertTrue(fingerprint("mandelbrot", "c", "full", cpu=2))

    def test_a_fingerprint_keeps_the_quiet_limits_not_their_code(self):
        parts = fingerprint_parts("matmul", "c", "full", cpu=2)
        self.assertEqual(parts["quiet"], LIMITS)
        build = build_parts("matmul", "c", "full")
        self.assertEqual(build["quiet"], LIMITS)
        names = [name for name, _ in build["files"]]
        self.assertNotIn("quiet.py", names)
        self.assertIn("measure.c", names)

    def test_a_compiler_a_script_runs_is_named_by_its_version(self):
        # Goose's build is a shell script, so the compiler's path is the shell's.
        parts = build_parts("blur", "goose", "full")
        self.assertTrue(parts["version"].startswith("goose "))

    @unittest.skipUnless(shutil.which("nix"), "needs nix")
    def test_two_fresh_shells_give_one_fingerprint(self):
        """Two `nix develop` shells on one checkout, started from different
        folders with different variables, agree on every language's
        fingerprint, and with this shell: a published sample is used again."""
        programs = {
            language: next(p for p in PROGRAMS if written_in(p, [language]))
            for language in LANGUAGES
        }
        code = (
            "import json, bench; print(json.dumps({l: bench.fingerprint(p, l, "
            f"'full', 2) for l, p in {programs!r}.items()}}))"
        )
        found = []
        for folder, noise in ((ROOT, "one"), (Path(tempfile.gettempdir()), "two")):
            done = subprocess.run(
                ["nix", "develop", str(ROOT), "--command", "python3", "-B", "-c", code],
                cwd=folder,
                env={**os.environ, "PYTHONPATH": str(ROOT), "BENCH_NOISE": noise},
                capture_output=True,
                text=True,
                check=True,
            )
            found.append(json.loads(done.stdout.splitlines()[-1]))
        here = {
            language: fingerprint(program, language, "full", 2)
            for language, program in programs.items()
        }
        self.assertEqual(found[0], found[1])
        self.assertEqual(found[0], here)


def entry(wall, rss=1):
    return {"run": [{"wall_ns": wall, "instructions": 1, "rss_bytes": rss}]}


class Origins(unittest.TestCase):
    def test_an_origin_has_programs_and_one_from_elsewhere_a_license(self):
        for origin, config in ORIGINS.items():
            with self.subTest(origin=origin):
                self.assertTrue(config["programs"])
                self.assertTrue(config["license"])
        folders = {path.parent.name for path in (ROOT / "origins").glob("*/LICENSE")}
        elsewhere = {name for name, spec in ORIGINS.items() if "upstream" in spec}
        self.assertEqual(folders, elsewhere)

    def test_a_program_is_a_folder_with_a_program_toml_and_from_an_origin(self):
        folders = {path.name for path in (ROOT / "programs").iterdir()}
        self.assertEqual(folders, set(PROGRAMS))
        for program, spec in PROGRAMS.items():
            with self.subTest(program=program):
                self.assertIn(spec["origin"], ORIGINS)

    def test_a_program_does_patterns_of_patterns_toml(self):
        for program, spec in PROGRAMS.items():
            with self.subTest(program=program):
                self.assertTrue(spec["patterns"])
                self.assertLessEqual(set(spec["patterns"]), set(PATTERNS))
                self.assertEqual(len(set(spec["patterns"])), len(spec["patterns"]))
        for pattern, spec in PATTERNS.items():
            with self.subTest(pattern=pattern):
                self.assertLessEqual({"name", "description"}, set(spec))
                self.assertTrue(having(pattern))

    def test_an_origin_links_to_where_it_comes_from(self):
        for origin, config in ORIGINS.items():
            with self.subTest(origin=origin):
                self.assertTrue(config["description"])
                for key in ("upstream", "website"):
                    if key in config:
                        self.assertTrue(config[key].startswith("https://"), key)

    def test_a_program_has_its_readme_and_output(self):
        for program in PROGRAMS:
            with self.subTest(program=program):
                for name in ("README.md", "expected.out"):
                    self.assertTrue((folder_of(program) / name).exists(), name)

    def test_a_program_is_in_every_language_of_its_origin(self):
        for program in PROGRAMS:
            origin = ORIGINS[origin_of(program)]
            # A program's `without` names the languages it leaves out, each
            # for a reason its README gives.
            without = PROGRAMS[program].get("without", [])
            with self.subTest(program=program):
                self.assertEqual(
                    written_in(program, LANGUAGES),
                    [name for name in origin["languages"] if name not in without],
                )
                for name in without:
                    self.assertIn(
                        LANGUAGES[name]["name"],
                        (folder_of(program) / "README.md").read_text(),
                    )

    def test_a_language_is_defined_in_full(self):
        for language, spec in LANGUAGES.items():
            with self.subTest(language=language):
                self.assertLessEqual(
                    {"name", "source", "comment", "build", "version"}, set(spec)
                )
                self.assertIn(spec["comment"], ("//", "#"))

    def test_a_name_is_a_program_a_pattern_an_origin_or_a_language(self):
        self.assertEqual(
            selected(["fft"]),
            (["fft"], list(LANGUAGES)),
        )
        self.assertEqual(
            selected(["fft", "polybench"])[0],
            ["jacobi-2d", "fft"],
        )
        self.assertEqual(selected(["allocation"])[0], having("allocation"))
        self.assertIn("deriv", having("recursion"))
        self.assertEqual(selected([]), (list(PROGRAMS), list(LANGUAGES)))

    def test_no_two_kinds_share_a_name(self):
        kinds = [set(PATTERNS), set(ORIGINS), set(LANGUAGES), set(PROGRAMS)]
        for one, other in itertools.combinations(kinds, 2):
            self.assertFalse(one & other)

    def test_goose_is_the_language(self):
        self.assertEqual(named("goose"), ("language", ["goose"]))
        programs, languages = selected(["goose"])
        self.assertEqual(languages, ["goose"])
        self.assertIn("blur", programs)
        self.assertIn("shapes", programs)

    def test_names_of_a_kind_add_up_and_kinds_narrow(self):
        self.assertEqual(selected(["n-body", "faun"]), (["n-body"], ["faun"]))
        self.assertEqual(selected(["go", "c"])[1], ["c", "go"])
        programs, languages = selected(["faun"])
        self.assertEqual(languages, ["faun"])
        self.assertEqual(
            programs, [program for program in PROGRAMS if written_in(program, ["faun"])]
        )

    def test_a_name_that_picks_nothing_is_refused(self):
        with unittest.mock.patch("bench.written_in", return_value=[]):
            with self.assertRaises(SystemExit):
                selected(["union-find", "cpp"])

    def test_an_unknown_name_is_refused_with_nearby_names(self):
        with self.assertRaisesRegex(SystemExit, "nearby: .*n-body"):
            named("nbody")
        with self.assertRaisesRegex(SystemExit, "Patterns: .*; origins: "):
            named("zzzzzz")


class Verification(unittest.TestCase):
    def test_one_language_must_match_the_baseline_before_timing(self):
        program = next(iter(PROGRAMS))
        other = next(
            name for name in written_in(program, LANGUAGES) if name != bench.BASELINE
        )
        cpus = os.sched_getaffinity(0)
        with (
            unittest.mock.patch.object(bench, "build_tool"),
            unittest.mock.patch.object(bench, "made_input"),
            unittest.mock.patch.object(bench, "check"),
            unittest.mock.patch.object(
                bench, "printed", side_effect=lambda p, lang, size: lang.encode()
            ),
            self.assertRaisesRegex(SystemExit, "disagree at the full size"),
        ):
            bench.prepare([program], [other], cpus, "full")


class Means(unittest.TestCase):
    def test_every_program_counts_once(self):
        self.assertAlmostEqual(
            programs_mean({"shapes": 4, "primes": 4, "matmul": 0.25}), 4 ** (1 / 3)
        )

    def test_a_program_that_does_no_work_is_left_out(self):
        # A program with no size to work at, as one that only prints a line.
        idle = {"idle": {"origin": "everyday", "patterns": ["io"], "args": ["Ada"]}}
        with unittest.mock.patch.dict(PROGRAMS, idle):
            self.assertAlmostEqual(programs_mean({"idle": 100, "shapes": 2}), 2)

    def test_a_mean_has_a_range_that_other_programs_would_give(self):
        low, high = bench.mean_range({"shapes": 2, "primes": 0.5, "matmul": 1})
        self.assertAlmostEqual(low * high, 1)
        self.assertAlmostEqual(high, 4 ** (1 / 3**0.5))
        self.assertIsNone(bench.mean_range({"shapes": 2}))

    def test_a_program_a_language_runs_twenty_times_faster_is_left_out(self):
        found = {"c": entry(20), "go": entry(21), "faun": entry(1)}
        self.assertEqual(left_out(found), {"faun"})
        self.assertEqual(left_out(found | {"faun": entry(1.01)}), set())
        # Every other language, not the slowest: ahead of one is not enough.
        found = {"c": entry(100), "go": entry(10), "faun": entry(0.9)}
        self.assertEqual(left_out(found), set())

    def test_a_program_a_language_runs_twenty_times_slower_is_left_out(self):
        found = {"c": entry(1), "go": entry(0.9), "faun": entry(20)}
        self.assertEqual(left_out(found), {"faun"})
        self.assertEqual(left_out(found | {"faun": entry(19.9)}), set())
        # Behind one language is not enough either.
        self.assertEqual(left_out(found | {"go": entry(2)}), set())
        # One language alone is ahead of none.
        self.assertEqual(left_out({"faun": entry(1)}), set())

    def test_a_program_the_baseline_holds_little_in_is_too_small_for_memory(self):
        self.assertTrue(bench.too_small({"c": entry(1, rss=9e6), "go": entry(1)}))
        self.assertFalse(bench.too_small({"c": entry(1, rss=1e7)}))
        self.assertTrue(bench.too_small({"go": entry(1, rss=1e9)}))


def everything(entry):
    return True


class Published(unittest.TestCase):
    def run_of(self, date, *programs):
        return {
            "date": date,
            "machine": {},
            "versions": {"c": f"cc {date}"},
            "sizes": "full",
            "guarded": True,
            "programs": [{"program": program, "language": "c"} for program in programs],
        }

    def test_each_program_comes_from_the_newest_run_to_have_it(self):
        merged = latest(
            [self.run_of("1", "a", "b"), self.run_of("2", "b"), self.run_of("3", "c")],
            keep=everything,
        )
        found = {entry["program"]: entry["version"] for entry in merged["programs"]}
        self.assertEqual(found, {"a": "cc 1", "b": "cc 2", "c": "cc 3"})
        self.assertEqual(merged["date"], "3")

    def test_a_measure_of_source_since_edited_is_kept_and_marked(self):
        run = self.run_of("1", "n-body", "gone")
        [entry] = latest([run])["programs"]
        self.assertEqual(entry["program"], "n-body")
        self.assertTrue(bench.edited(entry))
        entry["source"] = bench.source_digest("n-body", "c")
        self.assertFalse(bench.edited(entry))

    def test_what_a_tool_leaves_hidden_beside_a_source_is_not_of_it(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = bench.Path(folder)
            (folder / "main.zig").write_text("pub fn main() void {}\n")
            (folder / ".zig-cache").mkdir()
            (folder / ".zig-cache" / "o").write_text("")
            with unittest.mock.patch.object(bench, "folder_of", lambda _: folder):
                self.assertEqual(bench.own_files("x", "zig"), [folder / "main.zig"])

    def test_a_version_of_a_language_no_longer_here_is_not_shown(self):
        old = self.run_of("1", "a")
        old["versions"] = {"c": "1", "c-gone": "1"}
        self.assertEqual(latest([old], everything)["versions"], {"c": "1"})

    def test_a_run_of_one_language_keeps_the_others(self):
        faun = self.run_of("2", "a")
        faun["programs"] = [{"program": "a", "language": "faun"}]
        merged = latest([self.run_of("1", "a"), faun], everything)
        found = {entry["language"]: entry["date"] for entry in merged["programs"]}
        self.assertEqual(found, {"c": "1", "faun": "2"})

    def test_a_run_whose_measures_are_all_gone_says_nothing(self):
        # The newest run waited for quiet; an older one that did not has only
        # a measure of a language since taken out.
        newest = self.run_of("2", "towers")
        newest["programs"][0]["source"] = bench.source_digest("towers", "c")
        older = self.run_of("1") | {"guarded": False}
        older["programs"] = [{"program": "towers", "language": "rust-gone"}]
        merged = latest([older, newest])
        self.assertTrue(merged["guarded"])
        self.assertEqual(len(merged["programs"]), 1)

    def test_runs_on_another_machine_are_left_out(self):
        other = self.run_of("2", "a") | {"arch": "aarch64"}
        merged = latest(
            [self.run_of("1", "a"), other, self.run_of("3", "c")], everything
        )
        found = {entry["program"]: entry["version"] for entry in merged["programs"]}
        self.assertEqual(found, {"a": "cc 1", "c": "cc 3"})

    def test_each_machine_has_its_own_measures(self):
        arm = self.run_of("2", "a") | {"arch": "aarch64"}
        runs = [self.run_of("1", "a"), arm, self.run_of("3", "c")]
        self.assertEqual(computers(runs), [(None, "x86_64"), (None, "aarch64")])
        merged = latest(runs, everything, on=(None, "aarch64"))
        self.assertEqual(merged["date"], "2")
        self.assertEqual([entry["program"] for entry in merged["programs"]], ["a"])

    def test_the_machine_page_names_the_days(self):
        merged = latest(
            [self.run_of("1111", "a"), self.run_of("2222", "b")], everything
        )
        facts = {
            fact["name"]: fact["fact"]
            for fact in site_data.hardware(
                merged | {"machine": {"cpu": "A", "threads": 1, "kernel": "6"}}
            )
        }
        self.assertEqual(facts["Measured"], "1111 to 2222")


class Highlighting(unittest.TestCase):
    def test_only_colours_are_added(self):
        for spec in LANGUAGES.values():
            if "grammar" not in spec:
                continue
            for program in ORIGINS["everyday"]["programs"]:
                path = folder_of(program) / spec["source"]
                if not path.exists():
                    continue
                with self.subTest(path=path):
                    source = path.read_text()
                    html = highlighted(source, spec["grammar"])
                    self.assertIn('<span class="', html)
                    self.assertEqual(
                        unescape(re.sub(r"</?span[^>]*>", "", html)), source
                    )


class Site(unittest.TestCase):
    def test_the_heading_comment_is_left_out_of_the_code_shown(self):
        text = site_data.shown_source(
            "// Sudoku: solve puzzles.\n// After someone's.\n\nconst std = 1;\n", "//"
        )
        self.assertEqual(text, "const std = 1;\n")

    def test_the_methodology_links_the_site_and_the_repository(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / "methodology.md"
            site_data.page(ROOT / "METHODOLOGY.md", output, "methodology.html")
            shown = output.read_text()
        self.assertIn("](@/programs/fasta.md)", shown)
        self.assertIn("/blob/main/languages.toml)", shown)

    def test_a_program_is_shown_before_it_is_measured(self):
        results = {
            "date": "2026-01-01",
            "machine": {"cpu": "A CPU", "threads": 1, "kernel": "6"},
            "versions": {language: "1" for language in LANGUAGES},
            "sizes": "full",
            "guarded": True,
            "programs": [],
        }
        shown = site_data.data(results)["programs"]
        for program in PROGRAMS:
            with self.subTest(program=program):
                self.assertEqual(
                    [source["file"] for source in shown[program]["sources"]],
                    [
                        spec["source"]
                        for spec in LANGUAGES.values()
                        if (folder_of(program) / spec["source"]).is_file()
                    ],
                )
                self.assertEqual(shown[program]["rows"], [])

    def test_instructions_per_cycle_come_from_the_samples(self):
        sample = {"wall_ns": 1, "instructions": 30, "cycles": 10}
        self.assertEqual(site_data.instructions_per_cycle(sample), 3)
        self.assertIsNone(site_data.instructions_per_cycle({"instructions": 30}))
        shown = site_data.ran_table(
            {"c": {"run": [sample]}, "go": {"run": [sample | {"cycles": 20}]}},
            ["c", "go"],
        )
        cells = {row["name"]: row["cells"] for row in shown["rows"]}
        self.assertEqual(cells["Per cycle"], ["3.00", "1.50"])

    def test_how_it_ran_leaves_out_a_count_that_is_none_everywhere(self):
        none = {"run": [{"wall_ns": 2, "major_faults": 0, "system_ns": 0}]}
        some = {"run": [{"wall_ns": 1, "major_faults": 0, "system_ns": 5000}]}
        shown = site_data.ran_table({"c": none, "go": some}, ["go", "c", "rust"])
        self.assertEqual(shown["languages"], ["Go", "C"])
        labels = [row["name"] for row in shown["rows"]]
        self.assertNotIn("Major faults", labels)
        self.assertIn("System time (µs)", labels)
        self.assertEqual(labels[:2], ["Runs", "Spread"])

    def test_a_cell_is_shaded_by_how_far_it_is_from_the_baseline(self):
        self.assertEqual(
            [site_data.shade(r) for r in (None, 0.2, 0.45, 0.7, 0.9, 1.2, 1.3, 2.5, 9)],
            ["", "b3", "b2", "b1", "", "", "w1", "w2", "w3"],
        )

    def test_a_programs_table_is_fastest_first_against_the_baseline(self):
        with unittest.mock.patch.object(site_data, "edited", lambda _: False):
            found = site_data.program_rows(
                {
                    "c": {
                        "run": [
                            {"wall_ns": 2e9, "rss_bytes": 4e6},
                            {"wall_ns": 2.2e9, "rss_bytes": 4e6},
                        ]
                    },
                    "go": entry(1e9, rss=8e6),
                    "faun": {"run": [{"wall_ns": 2.1e9, "rss_bytes": 4e6}]},
                    "rust": {},
                }
            )
        self.assertEqual([row["name"] for row in found], ["Go", "C", "Faun"])
        self.assertEqual([row["baseline"] for row in found], [False, True, False])
        self.assertEqual(
            found[0]["cells"][:2],
            [
                {"text": "1.00 s", "times": "0.48", "class": "b2"},
                {"text": "8.00 MB", "times": "2.00", "class": "w2"},
            ],
        )
        self.assertEqual(
            found[1]["cells"][0], {"text": "2.10 s", "times": "1.00", "class": ""}
        )
        # Its one run is among the baseline's, so neither is ahead.
        self.assertEqual(found[2]["cells"][0]["class"], "close")
        self.assertEqual(found[1]["cells"][2]["text"], "–")

    def test_the_view_leaves_out_what_was_worked_out_ahead_of_time(self):
        entries = {program: {} for program in PROGRAMS}
        entries["blur"] = {"c": entry(100), "go": entry(400), "faun": entry(0.9)}
        entries["deriv"] = {"c": entry(100), "go": entry(400), "faun": entry(50)}
        languages = site_data.fastest_first(entries)
        self.assertEqual(languages[:3], ["faun", "c", "go"])
        with unittest.mock.patch.object(site_data, "edited", lambda _: False):
            shown = site_data.view(entries, languages)
        faun = shown["languages"][0]
        self.assertEqual(faun["means"][0], {"id": "time", "text": "0.50", "class": "b2"})
        # Each program counts in each of its patterns: blur in arrays and
        # integers, deriv in allocation and recursion.
        kinds = {
            kind["id"]: [cell["text"] for cell in kind["cells"][:3]]
            for kind in shown["kinds"]
        }
        self.assertEqual(kinds["arrays"], ["–", "1.00", "4.00"])
        self.assertEqual(kinds["recursion"], ["0.50", "1.00", "4.00"])
        cells = {row["page"]: row["cells"] for row in shown["programs"]}
        self.assertEqual(cells["programs/blur.md"][0]["text"], "1/111†")
        self.assertEqual(cells["programs/deriv.md"][2]["text"], "4.00")
        self.assertEqual(cells["programs/shapes.md"][0]["text"], "–")

    def test_times_nearer_than_the_machine_drifts_are_too_close_to_call(self):
        def near(measure, one, other):
            return site_data.close(measure, one, other)

        self.assertTrue(near("time", [102, 102, 102], [100, 100, 100]))
        self.assertFalse(near("time", [104, 104, 104], [100, 100, 100]))
        self.assertTrue(near("time", [110, 100, 120], [100, 99, 100]))
        # A file's size does not drift.
        self.assertFalse(near("binary", [102, 102, 102], [100, 100, 100]))

    def test_a_mean_of_memory_leaves_out_what_holds_too_little(self):
        entries = {program: {} for program in PROGRAMS}
        entries["blur"] = {"c": entry(1, rss=2e6), "go": entry(1, rss=1e6)}
        entries["deriv"] = {"c": entry(1, rss=2e7), "go": entry(1, rss=4e7)}
        with unittest.mock.patch.object(site_data, "edited", lambda _: False):
            shown = site_data.view(entries, ["c", "go"])
        means = {mean["id"]: mean["text"] for mean in shown["languages"][1]["means"]}
        self.assertEqual(means["memory"], "2.00")

    def test_an_edited_program_marks_its_cells_and_the_means_that_have_it(self):
        entries = {program: {} for program in PROGRAMS}
        entries["blur"] = {"c": entry(100), "go": entry(400) | {"stale": True}}
        entries["deriv"] = {"c": entry(100), "go": entry(400)}
        with unittest.mock.patch.object(
            site_data, "edited", lambda entry: "stale" in entry
        ):
            shown = site_data.view(entries, ["c", "go"])
        self.assertEqual(shown["languages"][0]["means"][0]["class"], "")
        self.assertEqual(shown["languages"][1]["means"][0]["class"], "w3 old")
        cells = {row["page"]: row["cells"][1] for row in shown["programs"]}
        self.assertEqual(cells["programs/blur.md"]["class"], "w3 old")
        self.assertEqual(cells["programs/deriv.md"]["class"], "w3")

    def test_every_program_is_the_repos_own_or_from_elsewhere(self):
        shown = site_data.view({program: {} for program in PROGRAMS}, [])
        count = {kind["id"]: kind["count"] for kind in shown["kinds"]}
        self.assertEqual(count["own"], len(ORIGINS["everyday"]["programs"]))
        self.assertEqual(count["own"] + count["adapted"], count["all"])

    def test_the_scale_squeezes_the_few_far_from_the_baseline_into_its_ends(self):
        near = [0.4, 0.6, *([1.0] * 60), 1.5, 2.8]
        scale = site_data.Scale([*near, 0.001, 9, 20], [*near, 9, 20])
        self.assertEqual((scale.low, scale.high), (0.5, 2))
        self.assertAlmostEqual(scale.place(1), 50)
        self.assertEqual(scale.place(0.5), scale.left)
        self.assertEqual(scale.place(20), 100)
        self.assertLess(scale.place(2.8), scale.place(9))
        # One that sets no end is held at it.
        self.assertEqual(scale.place(0.001), 0)
        texts = [text for _, text in scale.labels()]
        self.assertEqual(texts, ["<0.5", "1", ">2"])
        # With none beyond, there is nothing to squeeze.
        even = site_data.Scale([0.9, 1.0, 1.1], [0.9, 1.0, 1.1])
        self.assertEqual((even.left, even.right), (0, 0))
        self.assertEqual([text for _, text in even.labels()], ["0.5", "1", "2"])

    def test_a_figure_is_written_to_three_digits(self):
        self.assertEqual(
            [site_data.multiple(r) for r in (None, 0.000017, 0.0051, 0.02, 1.5, 24)],
            ["–", "1/58,824", "1/196", "0.02", "1.50", "24"],
        )
        self.assertEqual(
            [site_data.written(v, SIZE) for v in (225, 24_600, 2_090_000, 160e6)],
            ["225 B", "24.6 kB", "2.09 MB", "160 MB"],
        )


class WarmUp(unittest.TestCase):
    def test_a_warm_up_runs_until_its_time_has_passed_and_at_least_once(self):
        runs = []
        bench.warm_up(lambda: runs.append(1), seconds=0)
        self.assertEqual(len(runs), 1)
        runs.clear()
        with unittest.mock.patch("bench.time.monotonic", side_effect=[0, 1, 2, 3]):
            bench.warm_up(lambda: runs.append(1), seconds=3)
        self.assertEqual(len(runs), 3)

    def test_a_sample_taken_again_after_a_wait_is_warmed_first(self):
        import quiet

        guard = quiet.Guard(3600)
        done = []
        guard.wait = lambda cpu=None: done.append("wait")
        with unittest.mock.patch.object(quiet, "Activity") as activity:
            activity.return_value.others.side_effect = [(0, 0, True), (0, 0, False)]
            guard.sample(
                lambda: done.append("take") or {"cpu_ns": 0},
                warm=lambda: done.append("warm"),
            )
        self.assertEqual(done, ["take", "wait", "warm", "take"])

    def test_a_disturbed_sample_is_handed_over_as_it_is_dropped(self):
        import quiet

        guard = quiet.Guard(3600)
        guard.wait = lambda cpu=None: None
        taken, gone = iter([{"cpu_ns": 1}, {"cpu_ns": 2}]), []
        with unittest.mock.patch.object(quiet, "Activity") as activity:
            activity.return_value.others.side_effect = [(3, 0, True), (0, 0, False)]
            kept = guard.sample(lambda: next(taken), drop=gone.append)
        self.assertEqual(kept["cpu_ns"], 2)
        self.assertEqual(gone, [{"cpu_ns": 1, "others": 3}])


class HugePages(unittest.TestCase):
    def sampled(self, counts):
        """How many samples were taken where the kernel's count of refusals
        reads `counts`, one before each sample and one after."""
        import quiet

        guard = quiet.Guard(3600)
        guard.wait = lambda cpu=None: None
        taken, counts = [], iter(counts)
        with (
            unittest.mock.patch.object(
                quiet.Activity, "others", lambda self, own=0.0: (0.0, 0.0, False)
            ),
            unittest.mock.patch.object(
                quiet, "huge_pages_refused", lambda: next(counts)
            ),
        ):
            guard.sample(lambda: taken.append(1) or {"cpu_ns": 0})
        return len(taken)

    def test_the_kernel_counts_refusals(self):
        vmstat = "thp_fault_alloc 9\nthp_fault_fallback 4\nthp_fault_fallback_charge 1"
        self.assertEqual(huge_pages_refused(vmstat), 4)
        self.assertEqual(huge_pages_refused("nr_free_pages 1"), 0)

    def test_the_kernels_setting_is_the_one_in_brackets(self):
        self.assertEqual(huge_pages("always [madvise] never\n"), "madvise")
        self.assertIsNone(huge_pages(""))

    def test_a_sample_refused_a_huge_page_is_taken_again(self):
        self.assertEqual(self.sampled([5, 5]), 1)
        self.assertEqual(self.sampled([5, 6, 6, 6]), 2)

    def test_a_run_that_keeps_being_refused_stops(self):
        with self.assertRaisesRegex(SystemExit, "compact_memory"):
            self.sampled(range(99))


class Inputs(unittest.TestCase):
    def test_a_program_reads_its_file_from_memory(self):
        program = next(p for p, spec in PROGRAMS.items() if "file" in spec)
        name = PROGRAMS[program]["file"]
        with in_memory(program, "full") as folder:
            self.assertEqual(folder.parent, Path("/dev/shm"))
            self.assertEqual(
                (folder / name).read_bytes(),
                (ROOT / "programs" / program / name).read_bytes(),
            )
        self.assertFalse(folder.exists())


def at(clock, wall=0.2):
    """A sample of `wall` seconds at `clock` GHz."""
    return {"wall_ns": wall * 1e9, "cpu_ns": wall * 1e9, "cycles": clock * wall * 1e9}


class Clock(unittest.TestCase):
    def test_a_sample_at_a_low_clock_is_left_out_and_another_taken(self):
        slow, fast = at(4.3), at(5.3)
        self.assertFalse(bench.enough([slow, slow, slow, fast, slow]))
        taken = [slow, slow, slow, fast, slow, fast, fast, fast, fast]
        self.assertTrue(bench.enough(taken))
        self.assertEqual(bench.chosen(taken), [fast] * 5)
        self.assertTrue(bench.enough([at(5.2), at(5.3)] * 3))

    def test_what_is_not_chosen_is_dropped(self):
        slow, fast = [at(4.3) for _ in range(4)], [at(5.3) for _ in range(6)]
        self.assertEqual(bench.dropped([*slow, *fast]), [*slow, fast[5]])
        self.assertEqual(bench.dropped(fast[:5]), [])

    def test_a_program_whose_clock_never_settles_ends(self):
        taken = [at(3 + trial / 4) for trial in range(15)]
        self.assertFalse(bench.enough(taken[:14]))
        self.assertTrue(bench.enough(taken))
        self.assertEqual(bench.chosen(taken), taken[:9:-1])

    def test_samples_without_a_count_of_cycles_all_count(self):
        taken = [{"wall_ns": 1, "cpu_ns": 1, "cycles": None}] * 5
        self.assertTrue(bench.enough(taken))
        self.assertEqual(bench.chosen(taken), taken)

    def test_published_samples_are_not_chosen_from_again(self):
        with tempfile.TemporaryDirectory() as directory:
            progress = Progress(Path(directory) / "full.progress")
        progress.samples["ran"] = {"run": [at(4), at(5), at(5), at(5), at(5)]}
        self.assertFalse(progress.ran("ran"))
        progress.samples["ran"]["chosen"] = True
        self.assertTrue(progress.ran("ran"))


class Shift(unittest.TestCase):
    def test_each_sample_has_its_own_place_for_the_stack(self):
        sizes = [len(bench.shifted(trial)["BENCH_SHIFT"]) for trial in range(6)]
        self.assertEqual(len(set(sizes)), 5)
        self.assertEqual(sizes[5], sizes[0])
        # A stack is aligned to 16 bytes, and a page is where it starts over.
        self.assertTrue(all(size % 16 == 0 and size < 4096 for size in sizes))


class Drift(unittest.TestCase):
    def test_the_steadiest_program_of_each_language_is_timed_again(self):
        with tempfile.TemporaryDirectory() as directory:
            progress = Progress(Path(directory) / "full.progress")
        steady, loose, short = [at(5)] * 5, [at(5), at(5, 0.3)] * 3, [at(5, 0.01)] * 5
        for key, samples in (("a", loose), ("b", steady), ("c", short)):
            progress.samples[key] = {"run": samples}
        every = {
            "blur": {"c": ("", "a"), "go": ("", "a")},
            "deriv": {"c": ("", "b"), "go": ("", "none")},
            "fft": {"c": ("", "c")},
        }
        self.assertEqual(
            bench.references(every, progress),
            {("deriv", "c"): steady, ("blur", "go"): loose},
        )

    def test_a_machine_that_has_changed_stops_the_run(self):
        kept = {("blur", "c"): [at(5)] * 5}
        [found] = bench.hold_to(kept, lambda program, language: [at(5, 0.203)] * 5)
        self.assertEqual((found["program"], found["language"]), ("blur", "c"))
        self.assertAlmostEqual(found["ratio"], 1.015)
        for wall in (0.19, 0.21):
            with self.assertRaisesRegex(SystemExit, "--afresh"):
                bench.hold_to(kept, lambda program, language: [at(5, wall)] * 5)


class Units(unittest.TestCase):
    def written(self, units, values):
        column = Column(units, values)
        return column.unit, [column.write(value) for value in values]

    def test_a_column_has_one_unit(self):
        self.assertEqual(
            self.written(SIZE, [24_600, 2_090_000]), ("kB", ["25", "2,090"])
        )
        self.assertEqual(
            self.written(SIZE, [225, 1_600_000]), ("kB", ["0.2", "1,600.0"])
        )
        self.assertEqual(
            self.written(TIME, [13.5e6, 89.5e6, None]), ("ms", ["13.5", "89.5", "-"])
        )
        self.assertEqual(self.written(TIME, [403e6, 904e6]), ("s", ["0.40", "0.90"]))
        self.assertEqual(self.written(SIZE, [60, 115]), ("B", ["60", "115"]))


if __name__ == "__main__":
    unittest.main()
