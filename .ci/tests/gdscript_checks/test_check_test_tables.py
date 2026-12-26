import contextlib
import io
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "gdscript"))

import check_test_tables as check

MIXED = """
var reach_cases: Array = (
	ParameterFactory
	. named_parameters(
		["seconds", "reaches"],
		[
			[0.2, false],  # too little time, [so] "no"
			[0.5, true],
		]
	)
)


func test_reach(row = use_parameters(reach_cases)) -> void:
	pass
"""

BOOL_INPUT = """
var notch_cases: Array = ParameterFactory.named_parameters(
	["has_broken", "expected"],
	[
		[false, 5],
		[true, 1],
	]
)
"""


def names(source):
    return [name for name, _line in check.mixed_tables(source)]


def run_on(path, source):
    """The exit code and output of the check on one file, run from a temporary repository root."""

    with tempfile.TemporaryDirectory() as root, contextlib.chdir(root):
        os.makedirs(os.path.dirname(path))
        Path(path).write_text(source, encoding="utf-8")
        output = io.StringIO()

        with contextlib.redirect_stdout(output):
            status = check.main([path])

    return status, output.getvalue()


class Fails(unittest.TestCase):
    def test_a_named_table_that_expects_both_answers_fails_with_file_line_and_name(self):
        status, output = run_on("tests/unit/test_reach.gd", MIXED)

        self.assertEqual(status, 1)
        self.assertIn("tests/unit/test_reach.gd:4: `reach_cases`", output)
        self.assertIn("give each behaviour its own test", output)
        self.assertIn("tests/TESTING.md, Parameterised tests", output)

    def test_a_table_written_in_the_test_signature_is_named_for_the_test(self):
        source = "func test_reach(\n\trow = use_parameters([[1, true], [2, false]])\n) -> void:\n\tpass\n"

        self.assertEqual(names(source), ["test_reach"])

    def test_a_plain_array_variable_passed_to_use_parameters_fails(self):
        source = "const CASES := [[1, true], [2, false]]\nfunc test_x(row = use_parameters(CASES)):\n\tpass\n"

        self.assertEqual(names(source), ["CASES"])

    def test_a_plain_array_returned_by_a_helper_fails(self):
        source = """func test_x(row = use_parameters(_rows())):
	pass


func _rows() -> Array:
	return [[1, true], [2, false]]
"""

        self.assertEqual(names(source), ["_rows"])

    def test_nested_arrays_comments_and_strings_with_brackets_parse(self):
        source = """var cases = ParameterFactory.named_parameters(
	["arrivals", "key", "expected"],
	[
		[[1.0, 2.0], "a, ] # b", true],  # trailing ], false
		# [[0], "", true],
		[[INF], 'c,[', false],
	]
)
"""

        self.assertEqual(names(source), ["cases"])


class Passes(unittest.TestCase):
    def test_a_bool_input_column_passes(self):
        self.assertEqual(run_on("tests/unit/test_wear.gd", BOOL_INPUT), (0, ""))

    def test_a_file_outside_unit_tests_passes(self):
        self.assertEqual(run_on("tests/node/test_reach.gd", MIXED), (0, ""))

    def test_a_table_with_one_answer_throughout_passes(self):
        self.assertEqual(names(MIXED.replace("[0.2, false]", "[0.2, true]")), [])

    def test_a_single_column_of_bools_passes(self):
        self.assertEqual(names("func test_x(flag = use_parameters([true, false])):\n\tpass\n"), [])
        self.assertEqual(names("func test_x(row = use_parameters([[true], [false]])):\n\tpass\n"), [])

    def test_a_commented_out_row_does_not_count(self):
        source = "var cases = use_parameters([\n\t[1, true],\n\t# [2, false],\n])\n"

        self.assertEqual(names(source), [])


if __name__ == "__main__":
    unittest.main()
