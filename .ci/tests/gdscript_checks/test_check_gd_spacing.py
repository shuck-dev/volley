import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "gdscript"))

import check_gd_spacing as check
from spacing import declarations, function_bodies


def inserts(source):
    return declarations.find_spread_statement_inserts(source.split("\n"))


def body_inserts(*body):
    return inserts("\n".join(["func _ready() -> void:", *[f"\t{line}" for line in body]]))


class SpacedSpreadStatements(unittest.TestCase):
    def test_spacing_check_separates_bunched_multiline_calls(self):
        found = body_inserts("add_toggle(", "\tfirst,", ")", "add_toggle(", "\tsecond,", ")")

        self.assertEqual(found, [4])

    def test_spacing_check_separates_top_level_multiline_const(self):
        source = "const FIRST := 1\nconst SPREAD := [\n\t1,\n]\nconst LAST := 2"

        self.assertEqual(inserts(source), [1, 4])

    def test_one_line_if_with_multiline_call_takes_no_blank(self):
        found = body_inserts("step()", "if ready: call(", "\t1,", ")", "step()")

        self.assertEqual(found, [])

    def test_spacing_check_separates_multiline_assignment_and_return(self):
        cases = ["total = sum(", "total += sum(", "return sum("]

        for opening in cases:
            with self.subTest(opening=opening):
                self.assertEqual(body_inserts("step()", opening, "\t1,", ")", "step()"), [2, 5])

    def test_blank_goes_above_comment_of_multiline_call(self):
        self.assertEqual(body_inserts("step()", "# explained", "call(", "\t1,", ")"), [2])

    def test_multiline_call_alone_in_block_needs_no_blank(self):
        self.assertEqual(body_inserts("if ready:", "\tcall(", "\t\t1,", "\t)", "step()"), [])

    def test_multiline_control_header_takes_no_blank_from_spread_rule(self):
        cases = ["if check(", "while check(", "for item in list(", "match pick("]

        for opening in cases:
            with self.subTest(opening=opening):
                self.assertEqual(body_inserts("step()", opening, "\t1,", "):", "\tpass"), [])

    def test_backslash_continuation_line_takes_no_blank(self):
        self.assertEqual(body_inserts("var total = base \\", "+ sum(", "\t1,", ")"), [])

    def test_multiline_signal_outside_function_takes_no_blank(self):
        source = "const SHORT := 1\nsignal changed(\n\tvalue: int,\n)\nsignal closed"

        self.assertEqual(inserts(source), [])

    def test_consecutive_grouped_calls_stay_together(self):
        cases = ["assert_eq(", "changed.emit(", "add_child("]

        for opening in cases:
            with self.subTest(opening=opening):
                found = body_inserts(opening, "\t1,", ")", opening, "\t2,", ")")

                self.assertEqual(found, [])

    def test_multiline_assert_is_separated_from_other_statements(self):
        self.assertEqual(body_inserts("step()", "assert_eq(", "\t1,", ")", "step()"), [2, 5])


class SpacedLocalSpreadDeclarations(unittest.TestCase):
    def test_spacing_check_separates_local_multiline_declaration_from_use(self):
        source = (
            "func _ready() -> void:\n"
            "\tvar at_delay_edge := _make_flight(\n"
            "\t\ttarget, Vector2.RIGHT\n"
            "\t)\n"
            "\tat_delay_edge.age = ATTRACT_DELAY\n"
            "\n"
            "\tvar outside_landing := _make_flight(\n"
            "\t\ttarget, Vector2.RIGHT\n"
            "\t)\n"
            "\toutside_landing.age = ATTRACT_DELAY + 1.0"
        )

        self.assertEqual(inserts(source), [4, 9])

    def test_spacing_check_adds_blank_above_multiline_declaration_when_short_var_precedes(self):
        source = (
            "func _ready() -> void:\n"
            "\tvar short := 1\n"
            "\tvar spread := [\n"
            "\t\t1,\n"
            "\t]\n"
            "\treturn"
        )

        self.assertEqual(inserts(source), [2, 5])

    def test_blank_goes_above_comment_or_annotation_of_declaration(self):
        cases = [
            "\t# explained\n\tvar spread := [\n\t\t1,\n\t]",
            '\t@warning_ignore("unused_variable")\n\tvar spread := [\n\t\t1,\n\t]',
        ]

        for middle in cases:
            with self.subTest(middle=middle):
                source = f"func _ready() -> void:\n\tstep()\n{middle}"

                self.assertEqual(inserts(source), [2])

    def test_first_line_of_block_needs_no_blank_above(self):
        source = (
            "func _ready() -> void:\n"
            "\tvar spread := [\n"
            "\t\t1,\n"
            "\t]\n"
            "\treturn"
        )

        self.assertEqual(inserts(source), [4])

    def test_no_blank_is_added_above_comment_when_comment_opens_block(self):
        source = (
            "func _ready() -> void:\n"
            "\t# explained\n"
            "\tvar spread := [\n"
            "\t\t1,\n"
            "\t]\n"
            "\treturn"
        )

        self.assertEqual(inserts(source), [5])

    def test_no_blank_is_added_before_dedent(self):
        source = (
            "func _ready() -> void:\n"
            "\tif ready:\n"
            "\t\tvar spread := [\n"
            "\t\t\t1,\n"
            "\t\t]\n"
            "\treturn"
        )

        self.assertEqual(inserts(source), [])

    def test_no_blank_is_added_between_consecutive_short_vars(self):
        source = (
            "func _ready() -> void:\n"
            "\tvar first := 1\n"
            "\tvar second := 2"
        )

        self.assertEqual(inserts(source), [])


class GroupedAwaits(unittest.TestCase):
    def find_in_body(self, *body):
        return function_bodies.find_inserts(
            ["func _ready() -> void:", *[f"\t{line}" for line in body]]
        )

    def test_consecutive_awaits_may_stay_together(self):
        self.assertEqual(self.find_in_body("await click(first)", "await click(second)"), [])

    def test_await_after_another_statement_needs_blank_above(self):
        self.assertEqual(self.find_in_body("step()", "await click(first)"), [2])

    def test_await_after_nested_await_needs_blank_above(self):
        found = self.find_in_body("if ready:", "\tawait click(first)", "await click(second)")

        self.assertEqual(found, [3])


class FixesLocalSpreadDeclarations(unittest.TestCase):
    def test_fix_inserts_blank_line_once_when_run_twice(self):
        source = (
            "func _ready() -> void:\n"
            "\tvar spread := _make(\n"
            "\t\t1,\n"
            "\t)\n"
            "\tspread.use()\n"
            "\n"
        )
        expected = (
            "func _ready() -> void:\n"
            "\tvar spread := _make(\n"
            "\t\t1,\n"
            "\t)\n"
            "\n"
            "\tspread.use()\n"
            "\n"
        )

        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "a.gd"
            path.write_text(source)

            self.assertEqual(check.main(["--fix", str(path)]), 0)
            self.assertEqual(path.read_text(), expected)

            self.assertEqual(check.main(["--fix", str(path)]), 0)
            self.assertEqual(path.read_text(), expected)


if __name__ == "__main__":
    unittest.main()
