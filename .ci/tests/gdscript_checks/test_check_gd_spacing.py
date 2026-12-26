import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "gdscript"))

import check_gd_spacing as check
from spacing import declarations


def inserts(source):
    return declarations.find_spread_declaration_inserts(source.split("\n"))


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
