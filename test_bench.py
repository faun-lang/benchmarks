import re
import tempfile
import unittest
from html import unescape
from pathlib import Path

import history_data
import site_data
from bench import (
    BENCHMARKS,
    COLLECTION,
    CONFIG,
    Column,
    EXAMPLES,
    LANGUAGES,
    Progress,
    SIZE,
    TIME,
    across,
    fingerprint,
    stripped,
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
        prints = {fingerprint("n-body", *kind, cpu=2) for kind in kinds}
        self.assertEqual(len(prints), 3)


class Collection(unittest.TestCase):
    def test_an_example_is_in_every_language(self):
        for example in CONFIG["examples"]:
            with self.subTest(example=example):
                self.assertEqual(written_in(example, LANGUAGES), list(LANGUAGES))

    def test_a_benchmark_is_in_faun_and_has_its_folder_to_itself(self):
        for benchmark in COLLECTION["benchmarks"]:
            with self.subTest(benchmark=benchmark):
                self.assertNotIn(benchmark, CONFIG["examples"])
                self.assertIn("faun", written_in(benchmark, ["faun", "c-expert"]))
        folders = {path.name for path in BENCHMARKS.iterdir() if path.is_dir()}
        self.assertEqual(folders - {"results"}, set(COLLECTION["benchmarks"]))

    def test_across_compares_faun_with_each_other_program(self):
        def entry(wall, rss):
            return {"run": [{"wall_ns": wall, "instructions": 1, "rss_bytes": rss}]}

        entries = {"tree": {"c": entry(100, 10), "faun": entry(200, 5)}}
        *_, time, _, _, _, memory = across(entries, COLLECTION["order"])
        self.assertIn("| tree | 2.00 |", time)
        self.assertIn("| mean | 0.50 |", memory)


class Highlighting(unittest.TestCase):
    def test_only_colours_are_added(self):
        for language, spec in LANGUAGES.items():
            for path in EXAMPLES.glob(f"*/{spec['source']}"):
                with self.subTest(path=path):
                    source = path.read_text()
                    html = highlighted(source, language)
                    self.assertIn('<span class="', html)
                    self.assertEqual(
                        unescape(re.sub(r"</?span[^>]*>", "", html)), source
                    )


class Site(unittest.TestCase):
    def test_an_example_is_shown_before_it_is_measured(self):
        results = {
            "date": "2026-01-01",
            "machine": {"cpu": "A CPU", "threads": 1, "kernel": "6"},
            "versions": {language: "1" for language in LANGUAGES},
            "sizes": "full",
            "guarded": True,
            "programs": [],
        }
        shown = site_data.data(results)["examples"]
        self.assertEqual(len(shown["shapes"]["sources"]), len(LANGUAGES))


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
    def compiler(self, day, machine="here", **examples):
        """A compiler whose examples each took `(fingerprint, count)`."""
        found = {
            name: {"fingerprint": fingerprint, "instructions": count, "memory": count}
            for name, (fingerprint, count) in examples.items()
        }
        return {
            "date": f"2026-01-0{day}T00:00:00Z",
            "commit": str(day),
            "machine": machine,
            "examples": found,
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
        found = history_data.example_line(compilers, "a", "memory", history_data.COUNT)
        self.assertEqual(found["since"], "2026-01-02")

    def test_an_example_starts_again_when_it_is_rewritten(self):
        compilers = [
            self.compiler(1, b=("y", 1000)),
            self.compiler(2, b=("z", 9000)),
            self.compiler(3, b=("z", 4500)),
        ]
        found = history_data.example_line(
            compilers, "b", "instructions", history_data.COUNT
        )
        self.assertEqual(len(found["points"]), 2)
        self.assertEqual(
            (found["change"], found["since"]), ("50.0% less", "2026-01-02")
        )


if __name__ == "__main__":
    unittest.main()
