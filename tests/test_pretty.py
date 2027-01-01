"""Tests of bin/pretty: what is detected, and that no data is lost."""
import subprocess
import sys
import unittest
from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "bin/pretty"
sys.dont_write_bytecode = True
LOADER = SourceFileLoader("pretty", str(SCRIPT))
pretty = module_from_spec(spec_from_loader("pretty", LOADER))
LOADER.exec_module(pretty)

DOCKER = """\
CONTAINER ID   IMAGE          STATUS                     PORTS                NAMES
3f2a1b9c8d7e   nginx:latest   Up 2 hours                 0.0.0.0:80->80/tcp   web
9a8b7c6d5e4f   postgres:17    Exited (1) 5 minutes ago                        db
"""
DISKS_MACOS = """\
Filesystem       Size   Used  Avail Capacity iused ifree %iused  Mounted on
/dev/disk3s1s1  460Gi   15Gi  120Gi    12%    404k  1.3G    0%   /
map auto_home     0Bi    0Bi    0Bi   100%       0     0     -   /System/Volumes/Data/home
/dev/disk5s1    500Mi  480Mi   20Mi    96%       1   200    0%   /Volumes/My Disk
"""
PROCESSES = """\
USER         PID %CPU %MEM COMMAND
root           1  0.9  0.0 /sbin/init splash
dana      123456 12.5  3.1 python3 -m http.server
"""
MEMORY = """\
               total        used        free      shared  buff/cache   available
Mem:            15Gi       316Mi        15Gi        16Mi       165Mi        15Gi
Swap:             0B          0B          0B
"""


def run_pretty(text, *arguments):
    return subprocess.run([sys.executable, SCRIPT, *arguments], input=text, capture_output=True, encoding="utf-8")


class DetectionTest(unittest.TestCase):
    def test_kinds(self):
        samples = {
            '{"a": [1, 2]}': "json",
            '{"a": 1}\n{"a": 2}\n': "jsonl",
            "<a><b/></a>": "xml",
            "a,b\n1,2\n": "csv",
            "a\tb\n1\t2\n": "tsv",
            "A=1\nB=2\n": "env",
            "diff --git a/x b/x\n": "diff",
            "# Title\n\nText\n": "markdown",
            DOCKER: "table",
            DISKS_MACOS: "table",
            PROCESSES: "table",
            MEMORY: "table",
            "Hello, world\nJust text, here\n": "text",
            "one word\n": "text",
            "12\n": "text",
        }
        for text, kind in samples.items():
            with self.subTest(text=text):
                self.assertEqual(pretty.detect_kind(text), kind)


class TableTest(unittest.TestCase):
    def test_empty_cells_stay_in_their_column(self):
        self.assertEqual(pretty.read_table(DOCKER)[2][-2:], ["", "db"])

    def test_names_with_spaces(self):
        rows = pretty.read_table(DISKS_MACOS)
        self.assertEqual(rows[2][0], "map auto_home")
        self.assertEqual(rows[3][-1], "/Volumes/My Disk")

    def test_last_column_takes_the_rest(self):
        self.assertEqual(pretty.read_table(PROCESSES)[2], ["dana", "123456", "12.5", "3.1", "python3 -m http.server"])

    def test_row_labels_without_header(self):
        self.assertEqual(pretty.read_table(MEMORY)[1][:2], ["Mem:", "15Gi"])

    def test_long_cells_are_cut_quickly(self):
        self.assertEqual(pretty.shorten("日本語" * 100_000, 6), "日本…")

    def test_table_fits_the_terminal(self):
        painter = pretty.Painter(False)
        for line in pretty.draw_table(pretty.read_table(DOCKER), painter, 60).splitlines():
            self.assertEqual(pretty.get_width(line), 60)


class OutputTest(unittest.TestCase):
    def test_json_keeps_numbers_and_repeated_keys(self):
        result = run_pretty('{"a":1.10,"a":"x: {y}, \\u017c","b":[],"c":{}}')
        self.assertEqual(result.stdout, '{\n  "a": 1.10,\n  "a": "x: {y}, \\u017c",\n  "b": [],\n  "c": {}\n}\n')

    def test_json_lines(self):
        self.assertEqual(run_pretty('{"a":1}\n{"a":2}\n').stdout, '{\n  "a": 1\n}\n{\n  "a": 2\n}\n')

    def test_unknown_text_stays_as_it_is(self):
        for text in ("", "\n", "zażółć\n  gęślą, jaźń\n", "\x1b[31mred\x1b[0m\n", "{broken\n"):
            with self.subTest(text=text):
                self.assertEqual(run_pretty(text).stdout, text)

    def test_wrong_kind_stays_as_it_is(self):
        for kind in ("json", "jsonl", "table", "env", "xml"):
            with self.subTest(kind=kind):
                self.assertEqual(run_pretty("a b\nc\n", "--as", kind).stdout, "a b\nc\n")

    def test_no_colors_and_no_cuts_without_a_terminal(self):
        text = "a,b\n" + f"1,{'x' * 300}\n" * 600
        output = run_pretty(text).stdout
        self.assertNotIn("\x1b", output)
        self.assertEqual(output.count("x" * 300), 600)

    def test_missing_file(self):
        result = run_pretty("", "/nonexistent")
        self.assertEqual(result.returncode, 1)
        self.assertIn("No such file", result.stderr)


if __name__ == "__main__":
    unittest.main()
