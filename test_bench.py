import re
import tempfile
import unittest
from html import unescape
from pathlib import Path

import history_data
import site_data
from bench import (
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
    chosen,
    fingerprint,
    folder_of,
    latest,
    lines_of_code,
    mean_of_means,
    members,
    stripped,
    suite_mean,
    written_in,
)
from highlight import highlighted
from quiet import busy_seconds, disturbed


class Stripped(unittest.TestCase):
    def test_c_like(self):
        source = 'a = "// kept"; // gone\n/* gone\n too */ b = \'"\'; // gone'
        self.assertEqual(stripped(source, "//"), 'a = "// kept"; b = \'"\';')

    def test_rust_lifetime_is_not_a_character(self):
        source = "fn f<'a>(x: &'a str) {} // gone"
        self.assertEqual(stripped(source, "//"), "fn f<'a>(x: &'a str) {}")

    def test_faun(self):
        source = 'a = "# kept ${f({x: "}#"})} #" # gone\nb = \'#\' # gone'
        self.assertEqual(
            stripped(source, "#"), 'a = "# kept ${f({x: "}#"})} #" b = \'#\''
        )

    def test_lines_leave_out_blanks_and_comments(self):
        c = '/* a header\n   comment */\n\nint a; // gone\n  // gone\nchar *b = "//";\n'
        self.assertEqual(lines_of_code(c, "//"), 2)
        faun = "# gone\n\na = '#'\n    # gone\nb = \"#\" # gone\n"
        self.assertEqual(lines_of_code(faun, "#"), 2)


class Quiet(unittest.TestCase):
    def test_busy_leaves_out_idle_and_waiting(self):
        stat = "cpu 300 0 0 900 50 0 0 0 0 0\ncpu1 100 0 0 1 1 0 0 0 0 0\n"
        stat += "cpu11 200 0 0 1 1 0 0 0 0 0\nintr 5\n"
        self.assertEqual(busy_seconds(stat), 3)
        self.assertEqual(busy_seconds(stat, {1}), 1)

    def test_disturbed(self):
        self.assertFalse(disturbed(10, machine=10, core=0.1))
        self.assertTrue(disturbed(10, machine=20, core=0.1))
        self.assertTrue(disturbed(10, machine=10, core=1))
        # A tick or two in a short sample is not a disturbance.
        self.assertFalse(disturbed(0.01, machine=0.02, core=0.02))


class Resuming(unittest.TestCase):
    def test_samples_outlive_the_run(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "full.progress"
            Progress(path).add("key", "run", {"wall_ns": 1})
            self.assertEqual(Progress(path).of("key", "run"), [{"wall_ns": 1}])
            self.assertEqual(Progress(path).of("other", "run"), [])

    def test_fingerprint_tells_sizes_and_languages_apart(self):
        kinds = [("c", "full"), ("c", "quick"), ("faun", "full")]
        prints = {fingerprint("benchmarks-game/n-body", *kind, cpu=2) for kind in kinds}
        self.assertEqual(len(prints), 3)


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

    def test_a_program_has_its_readme_and_output_and_is_in_faun(self):
        for program in PROGRAMS:
            with self.subTest(program=program):
                for name in ("README.md", "expected.out"):
                    self.assertTrue((folder_of(program) / name).exists(), name)
                self.assertIn("faun", written_in(program, LANGUAGES))

    def test_the_tour_and_the_game_are_in_every_language(self):
        for program in PROGRAMS:
            if program.partition("/")[0] in ("tour", "benchmarks-game"):
                with self.subTest(program=program):
                    self.assertEqual(
                        written_in(program, LANGUAGES), ["c", "rust", "go", "faun"]
                    )

    def test_only_takes_a_program_a_suite_or_a_playlist(self):
        self.assertEqual(chosen("goose/sum"), ["goose/sum"])
        self.assertEqual(chosen("bedcov"), ["plb2/bedcov"])
        self.assertEqual(
            chosen("plb2,goose/sum"),
            ["plb2/sudoku", "plb2/bedcov", "plb2/matmul", "goose/sum"],
        )
        self.assertEqual(chosen("allocation"), members(PLAYLISTS["allocation"]))
        self.assertEqual(chosen(""), list(PROGRAMS))
        with self.assertRaises(SystemExit):
            chosen("sudoku")

    def test_a_playlist_names_only_programs_and_no_suite(self):
        for playlist, config in PLAYLISTS.items():
            with self.subTest(playlist=playlist):
                self.assertNotIn(playlist, SUITES)
                self.assertLessEqual(set(config.get("programs", [])), set(PROGRAMS))
                self.assertTrue(members(config))


class Means(unittest.TestCase):
    def test_a_group_of_many_counts_as_one_of_few(self):
        self.assertAlmostEqual(mean_of_means([[4, 4, 4, 4], [1]]), 2)

    def test_the_tour_is_the_mean_of_its_topics(self):
        # Two programs of one topic and one of another.
        ratios = {"tour/shapes": 4, "tour/quicksort": 4, "tour/primes": 1}
        self.assertAlmostEqual(suite_mean(ratios), 2)

    def test_a_program_that_does_no_work_is_left_out(self):
        self.assertAlmostEqual(suite_mean({"tour/greeting": 100, "tour/shapes": 2}), 2)

    def test_across_compares_faun_with_each_other_language(self):
        entries = {"goose/tree": {"c": entry(100, 10), "faun": entry(200, 5)}}
        *_, time, _, _, _, memory = across(entries)
        self.assertIn("| tree | 2.00 |", time)
        self.assertIn("| mean | 0.50 |", memory)

    def test_across_suites_is_the_mean_of_the_suites(self):
        entries = {
            "goose/tree": {"c": entry(400), "faun": entry(100)},
            "goose/sum": {"c": entry(400), "faun": entry(100)},
            "plb2/bedcov": {"c": entry(100), "faun": entry(100)},
        }
        time = across_suites(entries)[3]
        self.assertIn("| Goose | 0.25 |", time)
        self.assertIn("| mean  | 0.50 |", time)


class Published(unittest.TestCase):
    def run_of(self, date, *programs):
        return {
            "date": date,
            "machine": {},
            "versions": {"faun": date},
            "sizes": "full",
            "guarded": True,
            "programs": [{"program": program} for program in programs],
        }

    def test_each_program_comes_from_the_newest_run_to_have_it(self):
        merged = latest(
            [self.run_of("1", "a", "b"), self.run_of("2", "b"), self.run_of("3", "c")]
        )
        found = {entry["program"]: entry["faun"] for entry in merged["programs"]}
        self.assertEqual(found, {"a": "1", "b": "2", "c": "3"})
        self.assertEqual(merged["date"], "3")

    def test_runs_on_another_machine_are_left_out(self):
        other = self.run_of("2", "a") | {"arch": "aarch64"}
        merged = latest([self.run_of("1", "a"), other, self.run_of("3", "c")])
        found = {entry["program"]: entry["faun"] for entry in merged["programs"]}
        self.assertEqual(found, {"a": "1", "c": "3"})


class Highlighting(unittest.TestCase):
    def test_only_colours_are_added(self):
        for language, spec in LANGUAGES.items():
            for path in (ROOT / "suites/tour").glob(f"*/{spec['source']}"):
                with self.subTest(path=path):
                    source = path.read_text()
                    html = highlighted(source, language)
                    self.assertIn('<span class="', html)
                    self.assertEqual(
                        unescape(re.sub(r"</?span[^>]*>", "", html)), source
                    )


class Site(unittest.TestCase):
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
        self.assertEqual(len(shown["tour/shapes"]["sources"]), 4)
        self.assertEqual(len(shown["goose/tree"]["sources"]), 6)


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


class History(unittest.TestCase):
    def compiler(self, day, machine="here", **programs):
        """A compiler whose programs each took `(fingerprint, count)`."""
        found = {
            name: {"fingerprint": fingerprint, "instructions": count, "memory": count}
            for name, (fingerprint, count) in programs.items()
        }
        return {
            "date": f"2026-01-0{day}T00:00:00Z",
            "commit": str(day),
            "machine": machine,
            "programs": found,
        }

    def test_only_the_compiler_moves_the_index(self):
        compilers = [
            self.compiler(1, a=("x", 100), b=("y", 1000)),
            # Both halved.
            self.compiler(2, a=("x", 50), b=("y", 500)),
            # One was rewritten and another added, and neither is news.
            self.compiler(3, a=("x", 50), b=("z", 9000), c=("w", 7)),
            # The last one left out. The rest took twice as much.
            self.compiler(4, a=("x", 100), b=("z", 18000)),
        ]
        self.assertEqual(
            [
                round(value, 6)
                for value in history_data.index(compilers, "instructions")
            ],
            [1, 0.5, 0.5, 1],
        )

    def test_another_machine_moves_only_instructions(self):
        compilers = [
            self.compiler(1, a=("x", 100)),
            self.compiler(2, a=("x", 110), machine="there"),
            self.compiler(3, a=("x", 55), machine="there"),
        ]
        self.assertEqual(history_data.index(compilers, "memory"), [1, 1, 0.5])
        instructions = history_data.index(compilers, "instructions")
        self.assertEqual([round(value, 6) for value in instructions], [1, 1.1, 0.55])
        found = history_data.program_line(compilers, "a", "memory", history_data.COUNT)
        self.assertEqual(found["since"], "2026-01-02")

    def test_a_program_starts_again_when_it_is_rewritten(self):
        compilers = [
            self.compiler(1, b=("y", 1000)),
            self.compiler(2, b=("z", 9000)),
            self.compiler(3, b=("z", 4500)),
        ]
        found = history_data.program_line(
            compilers, "b", "instructions", history_data.COUNT
        )
        self.assertEqual(len(found["points"]), 2)
        self.assertEqual(
            (found["change"], found["since"]), ("50.0% less", "2026-01-02")
        )


if __name__ == "__main__":
    unittest.main()
