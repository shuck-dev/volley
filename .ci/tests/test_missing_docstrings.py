import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import check_comments
from comments import missing

CLASS_DOC = ["## A ball.", "extends Node", ""]


def flagged(*lines):
    return [
        index for index, _message in missing.find_missing_docstrings(list(lines), "scripts/a.gd")
    ]


def flagged_after_class_doc(*lines):
    return [index - len(CLASS_DOC) for index in flagged(*CLASS_DOC, *lines)]


class FindsMissingClassDocs(unittest.TestCase):
    def test_class_doc_counts_in_each_position(self):
        cases = [
            ["## A ball.", "class_name Ball", "extends Node"],
            ["class_name Ball", "extends Node", "## A ball.", "", "var speed := 1"],
            ["extends Node", "", "## A ball.", "## It bounces.", ""],
            ["@tool", '@icon("res://a.svg")', "## A ball.", "@abstract class_name Ball"],
            ["# gdlint: disable=max-public-methods", "## A ball.", "extends Node"],
        ]

        for lines in cases:
            with self.subTest(lines=lines):
                self.assertEqual(flagged(*lines), [])

    def test_plain_comment_between_doc_and_class_name_keeps_the_doc(self):
        self.assertEqual(
            flagged("## A ball.", "# gdlint: disable=max-file-lines", "class_name Ball"), []
        )

    def test_warning_ignore_above_class_name_keeps_the_doc(self):
        self.assertEqual(
            flagged("## A ball.", '@warning_ignore("unused_signal")', "class_name Ball"), []
        )

    def test_wrapped_annotation_keeps_the_doc(self):
        class_annotation = ["## A ball.", "@icon(", '\t"res://a).svg"', ")", "class_name Ball"]
        member_annotation = [
            "## Serves.",
            "@warning_ignore(",
            '\t"unused"',
            ")",
            "func serve() -> void:",
        ]

        self.assertEqual(flagged(*class_annotation), [])
        self.assertEqual(flagged_after_class_doc(*member_annotation), [])

    def test_comment_inside_wrapped_annotation_leaves_later_lines_checked(self):
        lines = [
            "## Where it starts.",
            "@export var start := Vector2( # in px",
            "\t0, 0)",
            "func serve() -> void:",
        ]

        self.assertEqual(flagged_after_class_doc(*lines), [3])

    def test_trailing_comment_on_an_annotation_keeps_the_doc(self):
        self.assertEqual(flagged("## A ball.", "@tool # why", "class_name Ball"), [])
        self.assertEqual(
            flagged_after_class_doc(
                "## Serves.", '@warning_ignore("x") # why', "func serve() -> void:"
            ),
            [],
        )

    def test_brackets_in_an_annotation_string_do_not_hide_a_function(self):
        self.assertEqual(
            flagged_after_class_doc('@warning_ignore("a(b)") func serve() -> void:'), [0]
        )

    def test_script_without_class_doc_is_flagged_on_first_line(self):
        cases = [
            ["class_name Ball", "extends Node"],
            ["extends Node", "", "## Emitted on a hit.", "signal hit"],
            ["extends Node", "# A ball.", ""],
        ]

        for lines in cases:
            with self.subTest(lines=lines):
                self.assertEqual(flagged(*lines), [0])


class FindsMissingMemberDocs(unittest.TestCase):
    def test_undocumented_export_is_flagged(self):
        for line in [
            "@export var speed := 1.0",
            "@export_range(0, 1) var speed := 1.0",
            '@export_tool_button("Go") var go',
        ]:
            with self.subTest(line=line):
                self.assertEqual(flagged_after_class_doc(line), [0])

    def test_export_grouping_annotation_needs_no_docstring(self):
        for line in ['@export_group("Aim")', '@export_subgroup("Aim")', '@export_category("Aim")']:
            with self.subTest(line=line):
                self.assertEqual(flagged_after_class_doc(line), [])

    def test_undocumented_public_function_is_flagged(self):
        cases = [
            "func serve() -> void:",
            "static func serve() -> void:",
            '@rpc("any_peer") func serve() -> void:',
            "@abstract func serve() -> void",
            "\tfunc serve() -> void:",
        ]

        for line in cases:
            with self.subTest(line=line):
                self.assertEqual(flagged_after_class_doc(line), [0])

    def test_underscore_function_needs_no_docstring(self):
        for line in [
            "func _ready() -> void:",
            "static func _clamp(speed: float) -> float:",
            "\tvar double := func(speed): return speed",
        ]:
            with self.subTest(line=line):
                self.assertEqual(flagged_after_class_doc(line), [])

    def test_docstring_above_annotation_counts(self):
        self.assertEqual(
            flagged_after_class_doc(
                "## Speed in px/s.", '@warning_ignore("unused")', "@export var speed := 1.0"
            ),
            [],
        )

    def test_plain_comment_does_not_count_as_docstring(self):
        self.assertEqual(flagged_after_class_doc("# Serves.", "func serve() -> void:"), [1])

    def test_undocumented_inner_class_is_flagged(self):
        for line in ["class Arrival:", "@abstract class Arrival:"]:
            with self.subTest(line=line):
                self.assertEqual(flagged_after_class_doc(line, "\tvar height := 0.0"), [0])

    def test_documented_or_underscore_inner_class_passes(self):
        for lines in [["## Where a ball lands.", "class Arrival:"], ["class _Arrival:"]]:
            with self.subTest(lines=lines):
                self.assertEqual(flagged_after_class_doc(*lines), [])

    def test_declaration_with_brackets_is_not_read_as_an_annotation(self):
        lines = [
            "## Where it starts.",
            "@export_range(0, 1) var start := Vector2(0, 0)",
            "func serve() -> void:",
        ]

        self.assertEqual(flagged_after_class_doc(*lines), [2])


class ChecksGameScriptsOnly(unittest.TestCase):
    def test_files_outside_scripts_are_not_checked(self):
        for path in ["tests/unit/test_a.gd", "addons/gut/scripts/a.gd", "scripts/a.py"]:
            with self.subTest(path=path):
                self.assertEqual(missing.find_missing_docstrings(["func serve():"], path), [])

    def test_check_fails_and_prints_fix_for_each_missing_docstring(self):
        with tempfile.TemporaryDirectory() as folder, contextlib.chdir(folder):
            Path("scripts").mkdir()
            Path("scripts/a.gd").write_text(
                "extends Node\n\n@export var speed := 1.0\n\n\nfunc serve() -> void:\n\tpass\n"
            )
            output = io.StringIO()

            with contextlib.redirect_stdout(output):
                exit_code = check_comments.main(["scripts/a.gd"])

        self.assertEqual(exit_code, 1)
        self.assertIn("scripts/a.gd:1: class has no ## doc", output.getvalue())
        self.assertIn("scripts/a.gd:3: @export has no ## doc", output.getvalue())
        self.assertIn("scripts/a.gd:6: public function has no ## doc", output.getvalue())


if __name__ == "__main__":
    unittest.main()
