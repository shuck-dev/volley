import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import check_comments
from comments import blocks, docstrings, references, sentences


def misplaced(comment):
    return references.misplaced_issue_reference(comment)


def is_trailing_reference(comment):
    return references.TRAILING_REFERENCES.search(comment) is not None


class RecognisesIssueReferences(unittest.TestCase):
    def test_trailing_reference_passes_for_each_citation_shape(self):
        for reference in ["godot-proposals#12224", "godot#64890", "#1363"]:
            with self.subTest(reference=reference):
                comment = f"The engine drops the signal, {reference}."

                self.assertFalse(misplaced(comment))
                self.assertTrue(is_trailing_reference(comment))

    def test_proposal_reference_is_one_token(self):
        token = references.ISSUE_REFERENCE_TOKEN.search("See godot-proposals#12224 here.")

        self.assertEqual(token.group(0), "godot-proposals#12224")

    def test_bare_proposals_name_is_not_reference(self):
        self.assertIsNone(references.ISSUE_REFERENCE_TOKEN.search("See godot-proposals for the idea."))
        self.assertIsNone(references.ISSUE_REFERENCE_TOKEN.search("See godot-proposals# for the idea."))

    def test_reference_mid_sentence_is_misplaced(self):
        self.assertTrue(misplaced("The engine drops godot-proposals#12224 on reload."))


class FlagsColonsInComments(unittest.TestCase):
    def test_prose_colon_is_flagged_in_each_comment_kind(self):
        cases = [
            ("a.gd", "# Waits here: the signal is late."),
            ("a.gd", "## The column: where balls gather."),
            ("a.py", "# Waits here: the signal is late."),
            ("a.sh", "# Waits here: the signal is late."),
            ("a.yml", "# Waits here: the signal is late."),
            ("a.yml", "# The token needs contents: read only."),
        ]

        for path, line in cases:
            with self.subTest(path=path, line=line):
                self.assertEqual(sentences.find_colons([line], path), [0])

    def test_colon_outside_code_span_is_flagged_when_another_is_inside(self):
        self.assertEqual(sentences.find_colons(["# Reads `a: b` here: always."], "a.gd"), [0])

    def test_colon_check_passes_allowed_colon_forms(self):
        cases = [
            ("a.gd", "# todo: #123 wire the signal."),
            ("a.gd", "# TODO: #123 wire the signal."),
            ("a.gd", "# Reads `key: value` from the file."),
            ("a.gd", "## Returns `{a: 1}` once built."),
            ("a.gd", "# gdlint: ignore=max-line-length"),
            ("a.py", "# noqa: E501"),
            ("a.py", "# type: ignore"),
            ("a.sh", "# shellcheck disable=SC2086"),
            ("a.sh", "#!/usr/bin/env bash"),
            ("a.gd", "# Loads from https://example.com/a.png once."),
            ("a.gd", "# Loads from res://scenes/a.tscn once."),
            ("a.yml", "#   run: python3 check.py"),
            ("a.gd", "## Returns [code]{a: 1}[/code] once built."),
            ("a.gd", "## Reads [code]key: value[/code] and [code]a: b[/code] from the file."),
            ("a.gd", "# Plain sentence, no colon."),
            ("a.gd", "# Hardcoded 16:9 resolutions, a 1:2 ratio and a 12:30 start."),
            ("a.gd", "x = 1  # a trailing comment, no colon."),
            ("a.gd", 'x = "a # b: c"'),
            ("a.gd", "x = 1  # gdlint: ignore=max-line-length"),
            ("a.py", "x = 1  # noqa: E501"),
            ("a.py", ")  # fmt: skip"),
            ("a.py", 'x = "a # b: c"'),
            ("a.gd", "# A 1:2:3 ratio and a 10:30:15 time."),
        ]

        for path, line in cases:
            with self.subTest(path=path, line=line):
                self.assertEqual(sentences.find_colons([line], path), [])

    def test_bbcode_span_hides_colon_only_in_docstring(self):
        self.assertEqual(sentences.find_colons(["# Reads [code]a: b[/code] here."], "a.gd"), [0])
        self.assertEqual(sentences.find_colons(["## Reads [code]a: b[/code] here: always."], "a.gd"), [0])

    def test_trailing_comment_colon_is_flagged_in_gd_and_py(self):
        for path in ["a.gd", "a.py"]:
            with self.subTest(path=path):
                self.assertEqual(sentences.find_colons(["x = 1  # a: b"], path), [0])

    def test_colon_beside_digits_is_flagged_when_prose_follows(self):
        self.assertEqual(sentences.find_colons(["# A 16:9 ratio: widescreen."], "a.gd"), [0])

    def test_colon_after_todo_marker_does_not_excuse_later_one(self):
        self.assertEqual(sentences.find_colons(["# todo: #1 fix this: later."], "a.gd"), [0])

    def test_comment_check_fails_and_reports_colon(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "a.gd"
            path.write_text("# Waits here: the signal is late.\n")

            with contextlib.redirect_stdout(io.StringIO()) as output:
                status = check_comments.main([str(path)])

        self.assertEqual(status, 1)
        self.assertTrue("comment uses a colon, say it as a plain sentence" in output.getvalue())


class FlagsUnmarkedDocstringNames(unittest.TestCase):
    def flagged(self, line, path="a.gd"):
        return [index for index, _ in docstrings.find_unmarked_docstring_names([line], path)]

    def test_backtick_in_docstring_is_flagged(self):
        self.assertEqual(self.flagged("## Reads `value` here."), [0])

    def test_bare_code_name_in_docstring_is_flagged(self):
        self.assertEqual(self.flagged("## It mirrors flight_point in the shader."), [0])
        self.assertEqual(self.flagged("## Counts soul_value per hit."), [0])
        self.assertEqual(self.flagged("## Caps at MAX_LEVELS."), [0])
        self.assertEqual(self.flagged("## Falls back to CharacterBody2D.is_on_floor when null."), [0])
        self.assertEqual(self.flagged("## Reads Ball.soul_value per hit."), [0])

    def test_bare_file_name_in_docstring_is_flagged(self):
        for name in ["ball.tscn", "soul_mote_flight.gdshaderinc", "icon.png", "capture.gd", "a.json"]:
            with self.subTest(name=name):
                self.assertEqual(self.flagged(f"## Defined in {name} beside it."), [0])

    def test_marked_names_pass(self):
        for line in [
            "## It mirrors [code]flight_point[/code] in the shader.",
            "## Counts [param soul_value] per hit.",
            "## Caps at [constant MAX_LEVELS].",
            "## Reads [member Ball.soul_value] and [method get_tier_by_key].",
            "## Defined in [code]ball.tscn[/code] beside it.",
            "## See https://example.com/some_page.html for more.",
            "## Plain words, no names.",
        ]:
            with self.subTest(line=line):
                self.assertEqual(self.flagged(line), [])

    def test_tutorial_line_passes(self):
        self.assertEqual(self.flagged("## @tutorial: https://example.com/flight_point"), [])

    def test_doc_tag_prose_is_checked(self):
        self.assertEqual(self.flagged("## @deprecated Use foo_bar instead."), [0])
        self.assertEqual(self.flagged("## @deprecated: Use [method foo_bar] instead."), [])

    def test_plain_comment_may_hold_backticks_and_bare_names(self):
        self.assertEqual(self.flagged("# Reads `flight_point` in ball.tscn here."), [])

    def test_docstring_name_check_skips_other_file_kinds(self):
        self.assertEqual(self.flagged("## Reads `flight_point` here.", "a.py"), [])

    def test_comment_check_fails_and_reports_bare_name_with_line_number(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "a.gd"
            path.write_text("extends Node\n\n## It mirrors flight_point here.\nvar x := 1\n")

            with contextlib.redirect_stdout(io.StringIO()) as output:
                status = check_comments.main([str(path)])

        self.assertEqual(status, 1)
        self.assertTrue(f"{path}:3: docstring names a code identifier bare" in output.getvalue())


class ChecksShaderComments(unittest.TestCase):
    def problems(self, source, path="a.gdshader"):
        with tempfile.TemporaryDirectory() as directory:
            shader = Path(directory) / path
            shader.write_text(source)

            with contextlib.redirect_stdout(io.StringIO()) as output:
                check_comments.main([str(shader)])

        return output.getvalue()

    def test_three_line_shader_block_is_flagged(self):
        source = "// One.\n// Two.\n// Three.\nshader_type canvas_item;\n"

        self.assertTrue("comment block runs to 3 lines" in self.problems(source))

    def test_two_line_shader_block_passes(self):
        self.assertEqual(self.problems("// One.\n// Two.\nshader_type canvas_item;\n"), "")

    def test_shader_blocks_are_counted_separately(self):
        source = "// One.\n// Two.\nuniform float a;\n// Three.\n// Four.\nuniform float b;\n"

        self.assertEqual(self.problems(source), "")

    def test_semicolon_in_shader_comment_is_flagged(self):
        self.assertTrue("semicolon" in self.problems("// One; two.\nuniform float a;\n"))

    def test_hash_line_in_shader_is_not_comment(self):
        self.assertEqual(self.problems('# one; two\n#include "res://a.gdshaderinc"\n'), "")

    def test_trailing_shader_comment_passes(self):
        self.assertEqual(self.problems("float a = 1.0; // one; two\n"), "")

    def test_shader_doc_comment_block_passes(self):
        self.assertEqual(self.problems("/**\n * One; two.\n * Three\n * Four\n */\nuniform float a;\n"), "")

    def test_shift_operator_is_not_heredoc(self):
        source = "int a = 1 << count;\n// One; two.\ncount\n"

        self.assertTrue("semicolon" in self.problems(source))

    def test_shader_include_file_is_checked(self):
        self.assertTrue("semicolon" in self.problems("// One; two.\n", "a.gdshaderinc"))

    def test_sentence_split_across_shader_lines_is_flagged(self):
        self.assertTrue("mid-sentence" in self.problems("// One sentence that\n// carries on.\n"))


class CapsCommentBlocks(unittest.TestCase):
    def blocks(self, source, path):
        return blocks.find_long_comment_blocks(source.split("\n"), path)

    def test_three_line_block_is_flagged_in_each_language(self):
        cases = {
            "a.gd": "# One.\n# Two.\n# Three.\nvar x := 1\n",
            "a.py": "# One.\n# Two.\n# Three.\nx = 1\n",
            "a.sh": "# One.\n# Two.\n# Three.\necho hi\n",
            "a.yml": "# One.\n# Two.\n# Three.\non: push\n",
            "a.yaml": "# One.\n# Two.\n# Three.\non: push\n",
            "a.gdshader": "// One.\n// Two.\n// Three.\nuniform float a;\n",
        }

        for path, source in cases.items():
            with self.subTest(path=path):
                self.assertEqual(self.blocks(source, path), [(0, 3)])

    def test_doc_comment_block_is_flagged_in_gdscript(self):
        self.assertEqual(self.blocks("## One.\n## Two.\n## Three.\nvar x := 1\n", "a.gd"), [(0, 3)])

    def test_one_and_two_line_blocks_pass(self):
        for source in ["# One.\nx = 1\n", "# One.\n# Two.\nx = 1\n"]:
            with self.subTest(source=source):
                self.assertEqual(self.blocks(source, "a.py"), [])

    def test_blank_line_splits_block(self):
        self.assertEqual(self.blocks("# One.\n# Two.\n\n# Three.\n# Four.\nx = 1\n", "a.sh"), [])

    def test_indented_block_is_counted(self):
        self.assertEqual(self.blocks("jobs:\n  # One.\n  # Two.\n  # Three.\n  build: {}\n", "a.yml"), [(1, 3)])

    def test_indent_change_splits_block(self):
        self.assertEqual(self.blocks("# One.\n# Two.\n  # Three.\nx: 1\n", "a.yml"), [])

    def test_doc_and_plain_comments_are_separate_blocks(self):
        self.assertEqual(self.blocks("## One.\n## Two.\n# Three.\n# Four.\nvar x := 1\n", "a.gd"), [])

    def test_exempt_lines_do_not_count_toward_block_length(self):
        cases = [
            ("a.sh", "#!/usr/bin/env bash\n# One.\n# Two.\necho hi\n"),
            ("a.sh", "# One.\n# shellcheck disable=SC2086\n# Two.\necho hi\n"),
            ("a.py", "# One.\n# noqa: E501\n# Two.\nx = 1\n"),
            ("a.yml", "# One.\n# Two.\n#   run: python3 check.py\non: push\n"),
        ]

        for path, source in cases:
            with self.subTest(source=source):
                self.assertEqual(self.blocks(source, path), [])

    def test_bullet_and_numbered_lines_count_toward_block_length(self):
        self.assertEqual(self.blocks("# One.\n# - a\n# - b\non: push\n", "a.yml"), [(0, 3)])
        self.assertEqual(self.blocks("# 1. a\n# 2. b\n# 3. c\non: push\n", "a.yml"), [(0, 3)])
        self.assertEqual(self.blocks("# One.\n# - a\non: push\n", "a.yml"), [])

    def test_comment_line_counts_when_no_space_follows_hash(self):
        self.assertEqual(self.blocks("#a\n#b\n#c\non: push\n", "a.yml"), [(0, 3)])

    def test_divider_and_bare_hash_lines_do_not_count(self):
        self.assertEqual(self.blocks("# One.\n#\n# Two.\n# ----\non: push\n", "a.yml"), [])

    def test_single_quote_docstring_body_is_not_comment_block(self):
        source = "'''Doc.\n# One.\n# Two.\n# Three.\n'''\n"

        self.assertEqual(self.blocks(source, "a.py"), [])

    def test_region_fold_markers_do_not_count(self):
        self.assertEqual(self.blocks("#region Setup\n# One.\n# Two.\n#endregion\nvar x := 1\n", "a.gd"), [])
        self.assertEqual(self.blocks("#region Setup\n# One.\n# Two.\n# Three.\n#endregion\n", "a.gd"), [(0, 3)])

    def test_directive_does_not_hide_third_prose_line(self):
        self.assertEqual(self.blocks("# One.\n# shellcheck disable=SC2086\n# Two.\n# Three.\necho hi\n", "a.sh"), [(0, 3)])

    def test_heredoc_body_is_not_comment_block(self):
        source = "cat <<EOF\n# One.\n# Two.\n# Three.\nEOF\n"

        self.assertEqual(self.blocks(source, "a.sh"), [])

    def test_python_docstring_body_is_not_comment_block(self):
        source = '"""Doc.\n# One.\n# Two.\n# Three.\n"""\n'

        self.assertEqual(self.blocks(source, "a.py"), [])

    def test_trailing_comments_do_not_join_block(self):
        self.assertEqual(self.blocks("a = 1  # One.\nb = 2  # Two.\nc = 3  # Three.\n", "a.py"), [])

    def test_comment_check_fails_and_reports_long_block(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "a.yml"
            path.write_text("# One.\n# Two.\n# Three.\non: push\n")

            with contextlib.redirect_stdout(io.StringIO()) as output:
                status = check_comments.main([str(path)])

        self.assertEqual(status, 1)
        self.assertTrue(f"{path}:1: comment block runs to 3 lines, keep it to two" in output.getvalue())

    def test_long_gdscript_header_is_reported_once(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "a.gd"
            path.write_text("## One.\n## Two.\n## Three.\n\nextends Node\n")

            with contextlib.redirect_stdout(io.StringIO()) as output:
                check_comments.main([str(path)])

        self.assertEqual(output.getvalue().count("runs to 3 lines"), 1)


if __name__ == "__main__":
    unittest.main()
