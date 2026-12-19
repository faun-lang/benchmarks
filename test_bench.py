import gzip
import itertools
import json
import os
import re
import shutil
import subprocess
import tempfile
import time
import unittest
import unittest.mock
from html import unescape
from pathlib import Path

import bench
import site_data
from bench import (
    FOCUSES,
    LANGUAGES,
    PLAYLISTS,
    PROGRAMS,
    ROOT,
    SIZE,
    SUITES,
    TIME,
    Column,
    Progress,
    across,
    across_suites,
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
    mean_of_means,
    measured_on,
    members,
    named,
    only_suite,
    plain,
    plain_and_tuned,
    selected,
    counted,
    source_bytes,
    stripped,
    suite_mean,
    suite_of,
    written_in,
)
from highlight import highlighted
from quiet import busy_seconds, disturbed, judged, machine_seconds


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

    def test_fauns_package_block_is_not_counted_as_source(self):
        source = (
            '# A program.\npackage {uses: {\n  md5: "https://x/{}.tar",\n'
            '  rng: "../rng"}}\n\nimport md5 {Md5}\nmain = 1\n'
        )
        self.assertEqual(lines_of_code(source, "#", "package"), 2)
        self.assertEqual(lines_of_code(source, "#"), 5)
        self.assertEqual(stripped(source, "#", "package"), "import md5 {Md5} main = 1")
        # Only a block at the top: a later one is code.
        later = "main = 1\npackage {uses: {}}\n"
        self.assertEqual(lines_of_code(later, "#", "package"), 2)
        self.assertEqual(LANGUAGES["faun"]["preamble"], "package")
        md5 = source_bytes("formats/md5", "faun")
        text = (ROOT / "suites/formats/md5/main.fn").read_text()
        self.assertNotIn("https", stripped(text, "#", "package"))
        self.assertLess(
            md5, len(gzip.compress(stripped(text, "#").encode(), 1, mtime=0))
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
        found = counted(source, "#", "package", "expect")
        self.assertEqual(
            found, 'f(x) -> x + 1\ng(x) -> (\n  x * 2\n)\nexpected = "expect ("\n'
        )
        self.assertEqual(lines_of_code(source, "#", "package", "expect"), 5)
        self.assertEqual(LANGUAGES["faun"]["checks"], "expect")
        text = (ROOT / "suites/koka/cfold/main.fn").read_text()
        self.assertNotIn("expect", stripped(text, "#", "package", "expect"))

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
                "plb2/bedcov": {"c": ("built", "ran"), "go": ("built", "ran")},
                "plb2/matmul": {"c": ("built", "ran"), "go": ("built", "short")},
                "plb2/sudoku": {"c": ("new", "ran")},
            }
            self.assertEqual(needing(every, progress), ["plb2/matmul", "plb2/sudoku"])

    def test_a_build_over_a_second_wants_one_sample_and_a_run_three(self):
        long = [{"wall_ns": 2e9}]
        self.assertEqual(wanted(long, "compile"), 1)
        self.assertEqual(wanted(long), 3)
        self.assertEqual(wanted([{"wall_ns": 1}], "compile"), 3)
        self.assertEqual(wanted([]), 5)

    def test_published_samples_keep_their_binary_size(self):
        entry = {
            "program": "plb2/bedcov",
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
        parts = fingerprint_parts("plb2/bedcov", "c", "full", cpu=2)
        build = build_parts("plb2/bedcov", "c", "full")
        self.assertEqual(parts["build"], build_fingerprint("plb2/bedcov", "c", "full"))
        self.assertNotIn("cpu", build)
        self.assertEqual(build["warm-up"], BUILD_WARM_UP_SECONDS)
        before = fingerprint("plb2/bedcov", "c", "full", 2)
        self.assertEqual(before, digest(parts))
        with unittest.mock.patch("bench.WARM_UP_SECONDS", 1.0):
            self.assertNotEqual(fingerprint("plb2/bedcov", "c", "full", 2), before)
            self.assertEqual(
                build_fingerprint("plb2/bedcov", "c", "full"), parts["build"]
            )

    def test_fingerprint_tells_sizes_and_languages_apart(self):
        kinds = [("c", "full"), ("c", "check"), ("go", "full")]
        prints = {fingerprint("benchmarks-game/n-body", *kind, cpu=2) for kind in kinds}
        self.assertEqual(len(prints), 3)

    def test_a_program_whose_output_is_not_text_has_a_fingerprint(self):
        self.assertTrue(fingerprint("benchmarks-game/mandelbrot", "c", "full", cpu=2))

    def test_a_fingerprint_keeps_the_quiet_limits_not_their_code(self):
        parts = fingerprint_parts("plb2/bedcov", "c", "full", cpu=2)
        self.assertEqual(parts["quiet"], LIMITS)
        build = build_parts("plb2/bedcov", "c", "full")
        self.assertEqual(build["quiet"], LIMITS)
        names = [name for name, _ in build["files"]]
        self.assertNotIn("quiet.py", names)
        self.assertIn("measure.c", names)

    def test_a_compiler_a_script_runs_is_named_by_its_version(self):
        # Goose's build is a shell script, so the compiler's path is the shell's.
        parts = build_parts("goose-bench/tree", "goose", "full")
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


class Suites(unittest.TestCase):
    def test_a_suite_has_a_folder_for_each_program_and_no_other(self):
        for suite, config in SUITES.items():
            with self.subTest(suite=suite):
                folder = ROOT / "suites" / suite
                for name in ("README.md", config["license"]):
                    self.assertTrue((folder / name).exists(), name)
                found = {path.name for path in folder.iterdir() if path.is_dir()}
                self.assertEqual(found, set(config["programs"]))
                self.assertLessEqual(set(config["languages"]), set(LANGUAGES))

    def test_a_program_has_one_focus_of_focus_toml(self):
        for program, spec in PROGRAMS.items():
            with self.subTest(program=program):
                self.assertIn(spec.get("focus"), FOCUSES)
        for focus, spec in FOCUSES.items():
            with self.subTest(focus=focus):
                self.assertLessEqual({"name", "description"}, set(spec))
                self.assertIn(focus, {spec["focus"] for spec in PROGRAMS.values()})

    def test_a_suite_links_to_where_it_comes_from(self):
        for suite, config in SUITES.items():
            with self.subTest(suite=suite):
                self.assertTrue(config["description"])
                for key in ("upstream", "website"):
                    if key in config:
                        self.assertTrue(config[key].startswith("https://"), key)

    def test_a_program_has_its_readme_and_output(self):
        for program in PROGRAMS:
            with self.subTest(program=program):
                for name in ("README.md", "expected.out"):
                    self.assertTrue((folder_of(program) / name).exists(), name)

    def test_a_program_is_in_every_language_of_its_suite(self):
        for program in PROGRAMS:
            suite = SUITES[suite_of(program)]
            # A program's `without` names the languages it leaves out, each
            # for a reason its README gives. Tuned versions are optional.
            without = PROGRAMS[program].get("without", [])
            plain_ones = [name for name in LANGUAGES if plain(name)]
            with self.subTest(program=program):
                self.assertEqual(
                    written_in(program, plain_ones),
                    [
                        name
                        for name in suite["languages"]
                        if plain(name) and name not in without
                    ],
                )
                for name in without:
                    self.assertIn(
                        LANGUAGES[name]["name"],
                        (folder_of(program) / "README.md").read_text(),
                    )

    def test_a_tuned_version_is_built_as_its_plain_one_is(self):
        spec = LANGUAGES["c-tuned"]
        self.assertEqual(spec["tuned"], "c")
        self.assertEqual(spec["name"], "C tuned")
        self.assertEqual(
            spec["build"],
            [part.replace("main.c", "tuned.c") for part in LANGUAGES["c"]["build"]],
        )
        self.assertNotIn("baseline", spec)
        self.assertFalse(plain("c-tuned"))
        self.assertIsNone(only_suite("c-tuned"))
        # A tuned source is no part of the plain version's fingerprint.
        parts = build_parts("goose-bench/tree", "c", "full")
        self.assertNotIn("tuned.c", [name for name, _ in parts["files"]])

    def test_a_language_is_defined_in_full(self):
        for language, spec in LANGUAGES.items():
            with self.subTest(language=language):
                self.assertLessEqual(
                    {"name", "source", "comment", "build", "version"}, set(spec)
                )
                self.assertIn(spec["comment"], ("//", "#"))

    def test_a_name_is_a_program_a_suite_a_playlist_or_a_language(self):
        self.assertEqual(
            selected(["goose-bench/sum"]),
            (["goose-bench/sum"], list(LANGUAGES)),
        )
        self.assertEqual(selected(["bedcov"])[0], ["plb2/bedcov"])
        self.assertEqual(
            selected(["plb2", "goose-bench/sum"])[0],
            ["goose-bench/sum", "plb2/sudoku", "plb2/bedcov", "plb2/matmul"],
        )
        self.assertEqual(selected(["allocation"])[0], members(PLAYLISTS["allocation"]))
        self.assertEqual(selected([]), (list(PROGRAMS), list(LANGUAGES)))

    def test_no_two_kinds_share_a_name(self):
        kinds = [set(SUITES), set(PLAYLISTS), set(LANGUAGES)]
        for one, other in itertools.combinations(kinds, 2):
            self.assertFalse(one & other)

    def test_goose_is_the_language(self):
        self.assertEqual(named("goose"), ("language", ["goose"]))
        programs, languages = selected(["goose"])
        self.assertEqual(languages, ["goose"])
        self.assertIn("goose-bench/sum", programs)
        self.assertIn("everyday/shapes", programs)

    def test_names_of_a_kind_add_up_and_kinds_narrow(self):
        self.assertEqual(
            selected(["n-body", "faun"]), (["benchmarks-game/n-body"], ["faun"])
        )
        self.assertEqual(selected(["go", "c"])[1], ["c", "go"])
        programs, languages = selected(["faun"])
        self.assertEqual(languages, ["faun"])
        self.assertEqual(
            programs, [program for program in PROGRAMS if written_in(program, ["faun"])]
        )

    def test_a_name_that_picks_nothing_is_refused(self):
        with self.assertRaises(SystemExit):
            selected(["goose-bench/blur", "go"])
        with self.assertRaises(SystemExit):
            selected(["everyday", "c-tuned"])

    def test_an_ambiguous_or_unknown_name_is_refused_with_nearby_names(self):
        with self.assertRaisesRegex(SystemExit, "everyday/sudoku, plb2/sudoku"):
            named("sudoku")
        with self.assertRaisesRegex(SystemExit, "nearby: .*n-body"):
            named("nbody")
        with self.assertRaisesRegex(SystemExit, "Suites: "):
            named("zzzzzz")

    def test_a_suite_named_as_a_language_holds_all_its_programs(self):
        for name in set(SUITES) & set(LANGUAGES):
            with self.subTest(name=name):
                self.assertEqual(named(name)[0], "suite")
                self.assertTrue(
                    all(
                        suite_of(program) == name
                        for program in PROGRAMS
                        if written_in(program, [name])
                    )
                )

    def test_a_playlist_names_only_programs_and_no_suite(self):
        for playlist, config in PLAYLISTS.items():
            with self.subTest(playlist=playlist):
                self.assertNotIn(playlist, SUITES)
                self.assertLessEqual(set(config.get("programs", [])), set(PROGRAMS))
                self.assertTrue(members(config))


class Means(unittest.TestCase):
    def test_a_group_of_many_counts_as_one_of_few(self):
        self.assertAlmostEqual(mean_of_means([[4, 4, 4, 4], [1]]), 2)

    def test_everyday_is_the_mean_of_its_topics(self):
        # Two programs of one topic and one of another.
        ratios = {
            "everyday/shapes": 4,
            "everyday/error-handling": 4,
            "everyday/primes": 1,
        }
        self.assertAlmostEqual(suite_mean(ratios), 2)

    def test_a_program_that_does_no_work_is_left_out(self):
        # A program with no size to work at, as one that only prints a line.
        idle = {"everyday/idle": {"topic": "Ideas", "args": ["Ada"]}}
        with unittest.mock.patch.dict(PROGRAMS, idle):
            self.assertAlmostEqual(
                suite_mean({"everyday/idle": 100, "everyday/shapes": 2}), 2
            )

    def test_across_gives_each_language_as_a_multiple_of_the_baseline(self):
        entries = {"goose-bench/tree": {"c": entry(100, 10), "go": entry(200, 5)}}
        *_, time, _, _, _, memory = across(entries)
        self.assertIn("| tree | 1.00 | 2.00 |", time)
        self.assertIn("| mean | 1.00 | 0.50 |", memory)

    def test_across_suites_is_the_mean_of_the_suites(self):
        entries = {
            "goose-bench/tree": {"c": entry(100), "go": entry(400)},
            "goose-bench/sum": {"c": entry(100), "go": entry(400)},
            "plb2/bedcov": {"c": entry(100), "go": entry(25)},
        }
        time = across_suites(entries)[3]
        self.assertIn("| Goose bench | 1.00 | 4.00 |", time)
        self.assertIn("| mean        | 1.00 | 1.00 |", time)

    def test_a_tuned_version_is_left_out_of_the_means_and_given_as_a_speedup(self):
        entries = {
            "goose-bench/tree": {"c": entry(100), "c-tuned": entry(50)},
            "plb2/bedcov": {"c": entry(100), "go": entry(400)},
        }
        found = across_suites(entries)
        self.assertNotIn("tuned", found[3])
        self.assertIn(
            "| goose-bench/tree | 2.00    |", "\n".join(plain_and_tuned(entries))
        )
        self.assertEqual(plain_and_tuned({"plb2/bedcov": entries["plb2/bedcov"]}), [])

    def test_a_program_a_language_runs_a_hundred_times_faster_is_left_out(self):
        self.assertEqual(left_out({"c": entry(100), "go": entry(1)}), {"go"})
        self.assertEqual(left_out({"c": entry(100), "go": entry(1.01)}), set())
        # Every other language, not the slowest: ahead of one is not enough.
        found = {"c": entry(100), "go": entry(50), "faun": entry(0.9)}
        self.assertEqual(left_out(found), set())
        # Its own tuned version is not another language, and one alone is none.
        self.assertEqual(left_out({"c": entry(100), "c-tuned": entry(0.1)}), set())
        self.assertEqual(left_out({"faun": entry(1)}), set())
        entries = {
            "goose-bench/tree": {"c": entry(100), "go": entry(400), "faun": entry(0.9)},
            "goose-bench/sum": {"c": entry(100), "go": entry(400), "faun": entry(50)},
        }
        *_, time, _, _, _, _, note = across(entries)
        self.assertIn("| tree | 1.00 | 4.00 | 0.01† |", time)
        self.assertIn("| mean | 1.00 | 4.00 | 0.50  |", time)
        self.assertTrue(note.startswith("† Left out"))
        self.assertIn("| Goose bench | 1.00 | 4.00 | 0.50 |", across_suites(entries)[3])
        shown = site_data.cells({"c": 1, "faun": 0.009}, ["c", "faun"], {"faun"})
        self.assertEqual(shown[1]["text"], site_data.times(0.009) + "†")
        self.assertIn("Left out", shown[1]["tip"])
        self.assertNotIn("tip", shown[0])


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

    def test_older_compilers_are_named(self):
        merged = latest(
            [self.run_of("1111", "a"), self.run_of("2222", "b")], everything
        )
        self.assertEqual(
            measured_on(merged["programs"], merged["versions"]),
            ["1111 with cc 1111", "2222"],
        )

    def test_a_run_of_one_language_keeps_the_others(self):
        faun = self.run_of("2", "a")
        faun["programs"] = [{"program": "a", "language": "faun"}]
        merged = latest([self.run_of("1", "a"), faun], everything)
        found = {entry["language"]: entry["date"] for entry in merged["programs"]}
        self.assertEqual(found, {"c": "1", "faun": "2"})

    def test_a_run_whose_measures_are_all_gone_says_nothing(self):
        # The newest run waited for quiet; an older one that did not has only
        # a measure of a source since taken out.
        newest = self.run_of("2", "goose-bench/push")
        older = self.run_of("1") | {"guarded": False}
        older["programs"] = [{"program": "goose-bench/push", "language": "rust-gone"}]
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

    def test_the_machine_page_names_the_target_and_days(self):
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
        self.assertTrue(facts["Target"].startswith("x86-64-v3"))


class Highlighting(unittest.TestCase):
    def test_only_colours_are_added(self):
        for spec in LANGUAGES.values():
            if "grammar" not in spec:
                continue
            for path in (ROOT / "suites/everyday").glob(f"*/{spec['source']}"):
                with self.subTest(path=path):
                    source = path.read_text()
                    html = highlighted(source, spec["grammar"])
                    self.assertIn('<span class="', html)
                    self.assertEqual(
                        unescape(re.sub(r"</?span[^>]*>", "", html)), source
                    )


class Site(unittest.TestCase):
    def test_a_license_notice_at_the_top_is_left_out_of_the_code_shown(self):
        def shown(path):
            return site_data.shown_source((ROOT / path).read_text(), "//")

        text, found = shown("suites/plb2/sudoku/main.c")
        self.assertTrue(text.startswith("// This file implements"))
        self.assertNotIn("Permission is hereby granted", text)
        self.assertEqual(found, {"lines": (3, 26), "name": "MIT license"})
        text, found = shown("suites/plb2/sudoku/main.zig")
        self.assertTrue(text.startswith("const std"))
        self.assertEqual(found["name"], "MIT license")
        # A credit and a description that names a license are no notices.
        text, found = shown("suites/benchmarks-game/n-body/main.c")
        self.assertTrue(text.startswith("/* The Computer Language Benchmarks Game"))
        self.assertIsNone(found)
        self.assertIsNone(shown("suites/are-we-fast-yet/richards/main.c")[1])

    def test_there_are_no_questions_and_the_methodology_links_the_suites(self):
        self.assertFalse((ROOT / "FAQ.md").exists())
        self.assertFalse((ROOT / "site/templates/faq.html").exists())
        for template in (ROOT / "site/templates").glob("*.html"):
            self.assertNotIn("faq", template.read_text().lower(), template.name)
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / "methodology.md"
            site_data.page(ROOT / "METHODOLOGY.md", output, "methodology.html")
            shown = output.read_text()
        self.assertIn("](@/suites.md)", shown)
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
        self.assertEqual(len(shown["everyday/shapes"]["sources"]), 7)
        self.assertEqual(len(shown["goose-bench/tree"]["sources"]), 7)

    def test_instructions_per_cycle_come_from_the_samples(self):
        sample = {"wall_ns": 1, "instructions": 30, "cycles": 10}
        self.assertEqual(site_data.instructions_per_cycle(sample), 3)
        self.assertIsNone(site_data.instructions_per_cycle({"instructions": 30}))
        shown = site_data.ran_table(
            {"c": {"run": [sample]}, "go": {"run": [sample | {"cycles": 20}]}}
        )
        at = [column["label"] for column in shown["columns"]].index("IPC")
        rows = shown["groups"][0]["rows"]
        self.assertEqual([row["cells"][at]["text"] for row in rows], ["3.00", "1.50"])

    def test_how_it_ran_leaves_out_a_count_that_is_none_everywhere(self):
        none = {"run": [{"wall_ns": 2, "major_faults": 0, "system_ns": 0}]}
        some = {"run": [{"wall_ns": 1, "major_faults": 0, "system_ns": 5000}]}
        shown = site_data.ran_table({"c": none, "go": some})
        labels = [column["label"] for column in shown["columns"]]
        self.assertNotIn("Major faults", labels)
        self.assertIn("System time (µs)", labels)
        self.assertEqual(labels[:2], ["Runs", "Spread"])

    def test_a_cell_is_shaded_by_how_far_it_is_from_the_baseline(self):
        self.assertEqual(
            [site_data.shade(r) for r in (None, 0.2, 0.45, 0.7, 0.9, 1.2, 1.3, 2.5, 9)],
            ["", "b3", "b2", "b1", "", "", "w1", "w2", "w3"],
        )

    def test_a_programs_figures_are_shaded_against_the_baselines(self):
        found = site_data.program_table(
            {
                "c": {"run": [{"wall_ns": 2e9, "rss_bytes": 1e6}]},
                "go": {"run": [{"wall_ns": 1e9, "rss_bytes": 5e6}]},
            }
        )
        rows = found["groups"][0]["rows"]
        self.assertEqual([cell["shade"] for cell in rows[0]["cells"]], ["b2", "w3"])
        self.assertEqual([cell["shade"] for cell in rows[1]["cells"]], ["", ""])
        summary = site_data.summary(
            [{"id": "time", "overall": {"c": 1.0, "go": 1.6}}], ["c", "go"]
        )
        self.assertEqual(summary["rows"][1]["cells"][0]["shade"], "w1")

    def test_the_summary_has_a_row_a_language_fastest_first(self):
        overall = [
            {"id": "time", "overall": {"c": 2.0, "go": 1.0}},
            {"id": "memory", "overall": {"c": 1.0, "go": 3.0}},
        ]
        found = site_data.summary(overall, ["c", "go"])
        self.assertEqual(found["columns"], ["Run time", "Memory"])
        self.assertEqual([row["language"] for row in found["rows"]], ["go", "c"])
        self.assertEqual(
            [cell["best"] for cell in found["rows"][1]["cells"]], [False, True]
        )

    def test_a_programs_table_is_fastest_first_in_fixed_units(self):
        found = site_data.program_table(
            {
                "c": {
                    "run": [
                        {"wall_ns": 2e9, "rss_bytes": 4e6},
                        {"wall_ns": 2.2e9, "rss_bytes": 4e6},
                    ]
                },
                "go": entry(1e9, rss=8e6),
                "rust": {},
            }
        )
        rows = found["groups"][0]["rows"]
        self.assertEqual([row["name"] for row in rows], ["Go", "C"])
        self.assertEqual(
            [column["label"] for column in found["columns"]][:2],
            ["Run time (s)", "Memory (MB)"],
        )
        self.assertEqual(
            [cell["text"] for cell in rows[0]["cells"][:2]], ["1.00", "8.00"]
        )
        self.assertEqual(
            [cell["text"] for cell in rows[1]["cells"][:2]], ["2.10", "4.00"]
        )
        self.assertEqual([cell["best"] for cell in rows[1]["cells"][:2]], [False, True])
        # A figure's multiple of C's is in its tip, with a run time's range.
        self.assertEqual(rows[0]["cells"][0]["tip"], "0.48× C's")
        self.assertEqual(rows[1]["cells"][0]["tip"], "2 runs, 2.00 to 2.20 s")

    def test_a_table_writes_multiples_as_the_summary_does(self):
        found = site_data.cells(
            {"c": 1.0, "go": 1.5, "rust": 24.0}, ["c", "go", "rust", "faun"]
        )
        self.assertEqual(
            [cell["text"] for cell in found], ["1.00×", "1.5×", "24×", "-"]
        )


class WarmUp(unittest.TestCase):
    def test_a_warm_up_runs_until_its_time_has_passed_and_at_least_once(self):
        runs = []
        bench.warm_up(lambda: runs.append(1), seconds=0)
        self.assertEqual(len(runs), 1)
        runs.clear()
        bench.warm_up(lambda: (runs.append(1), time.sleep(0.01)), seconds=0.05)
        self.assertGreaterEqual(len(runs), 4)

    def test_a_sample_taken_again_after_a_wait_is_warmed_first(self):
        import quiet

        guard = quiet.Guard(3600)
        done = []
        noisy = iter([True, False])
        guard.wait = lambda cpu=None: done.append("wait")
        with unittest.mock.patch.object(
            quiet.Activity,
            "others",
            lambda self, own=0.0: (0.0, 0.0, next(noisy)),
        ):
            guard.sample(
                lambda: done.append("take") or {"cpu_ns": 0},
                warm=lambda: done.append("warm"),
            )
        self.assertEqual(done, ["take", "wait", "warm", "take"])


class Shown(unittest.TestCase):
    def test_a_tiny_multiple_is_a_fraction(self):
        self.assertEqual(
            [site_data.times(r) for r in (0.000017, 0.0051, 0.02)],
            ["1/59,000×", "1/200×", "0.02×"],
        )

    def test_only_plain_versions_are_in_the_figures_across_programs(self):
        results = {
            "date": "2026-01-01",
            "machine": {"cpu": "A CPU", "threads": 1, "kernel": "6"},
            "versions": {language: "1" for language in LANGUAGES},
            "sizes": "full",
            "guarded": True,
            "programs": [],
        }
        shown = site_data.data(results)
        self.assertNotIn("c-tuned", [language["id"] for language in shown["languages"]])
        self.assertNotIn("c-tuned", shown["language_pages"])
        names = [
            source["name"]
            for source in shown["programs"]["goose-bench/tree"]["sources"]
        ]
        self.assertIn("C tuned", names)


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
