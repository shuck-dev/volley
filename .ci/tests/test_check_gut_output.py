import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import check_gut_output as gate

COLD_UID = (
    "WARNING: res://ui/theme.tres:3 - ext_resource, invalid UID: uid://abc - "
    "using text path instead: res://assets/ui/panel.png"
)
FAILED_LOADING = "ERROR: Failed loading resource: res://ui/theme.tres. Make sure resources have been imported."
ORPHANS = "    3 Orphans"
SUMMARY = ["Run Summary", "Scripts   12", "Tests     340", "Asserts   900", "Time      1.2s", "All tests passed"]


def errors_of(*lines):
    return [line for _, line in gate.classify(list(lines)).errors]


def warnings_of(*lines):
    return [line for _, line in gate.classify(list(lines)).warnings]


def run(lines, github=False):
    captured = io.StringIO()

    with contextlib.redirect_stdout(captured):
        status = gate.run_gate(lines, github)

    return status, captured.getvalue()


class PassesCleanOutput(unittest.TestCase):
    def test_a_clean_run_passes_and_prints_the_summary(self):
        status, printed = run(["noise"] + SUMMARY)

        self.assertEqual(status, 0)
        self.assertTrue("Tests     340" in printed)
        self.assertFalse("noise" in printed)


class FiltersColdCacheUids(unittest.TestCase):
    def test_cold_uid_warning_and_its_paired_error_pass_without_a_warning(self):
        lines = [COLD_UID.replace("assets/ui/panel.png", "ui/theme.tres"), FAILED_LOADING]

        self.assertEqual(errors_of(*lines), [])
        self.assertEqual(warnings_of(*lines), [])

    def test_a_failed_load_the_uid_warning_did_not_name_still_fails(self):
        self.assertEqual(errors_of(COLD_UID, FAILED_LOADING), [FAILED_LOADING])

    def test_a_failed_load_before_its_uid_warning_still_fails(self):
        self.assertEqual(errors_of(FAILED_LOADING, COLD_UID.replace("assets/ui/panel.png", "ui/theme.tres")), [FAILED_LOADING])


class FiltersMissingArt(unittest.TestCase):
    PARSE_ERROR = (
        "ERROR: res://ui/theme.tres:7 - Parse Error: [ext_resource] referenced non-existent resource at: "
        "res://assets/ui/panel.png"
    )

    def test_a_scene_referencing_missing_art_and_its_failed_load_pass(self):
        self.assertEqual(errors_of(self.PARSE_ERROR, FAILED_LOADING), [])

    def test_a_scene_referencing_a_theme_that_failed_on_missing_art_passes(self):
        scene = (
            "ERROR: res://scenes/shop.tscn:21 - Parse Error: [ext_resource] referenced non-existent resource at: "
            "res://ui/theme.tres."
        )

        self.assertEqual(errors_of(self.PARSE_ERROR, FAILED_LOADING, scene), [])

    def test_a_reference_to_a_resource_with_no_art_failure_before_it_fails(self):
        scene = (
            "ERROR: res://scenes/shop.tscn:21 - Parse Error: [ext_resource] referenced non-existent resource at: "
            "res://ui/theme.tres."
        )

        self.assertEqual(errors_of(scene, self.PARSE_ERROR), [scene])

    def test_a_standalone_failed_load_of_a_resource_fails(self):
        self.assertEqual(errors_of(FAILED_LOADING), [FAILED_LOADING])

    def test_a_failed_load_of_media_passes(self):
        for extension in ("png", "wav", "svg"):
            with self.subTest(extension=extension):
                self.assertEqual(errors_of(f"ERROR: Failed loading resource: res://assets/a.{extension}."), [])

    def test_a_missing_scene_reference_fails(self):
        line = (
            "ERROR: res://levels/a.tscn:4 - Parse Error: [ext_resource] referenced non-existent resource at: "
            "res://levels/b.tscn"
        )

        self.assertEqual(errors_of(line), [line])

    def test_a_missing_media_reference_outside_assets_fails(self):
        line = self.PARSE_ERROR.replace("res://assets/ui", "res://tests/ui")

        self.assertEqual(errors_of(line), [line])


class FiltersMissingImportedAudio(unittest.TestCase):
    def test_both_reports_of_an_audio_pointer_without_an_import_pass(self):
        path = "res://.godot/imported/hit.wav-0123abcdef.sample"

        self.assertEqual(errors_of(f"ERROR: Cannot open file '{path}'.", f"ERROR: Failed loading resource: {path}."), [])

    def test_an_imported_file_of_another_kind_still_fails(self):
        line = "ERROR: Failed loading resource: res://.godot/imported/ball.tscn-0123abcdef.scn."

        self.assertEqual(errors_of(line), [line])


class ReportsOtherLines(unittest.TestCase):
    def test_warnings_are_reported_not_blocking(self):
        status, printed = run(["WARNING: odd thing", "USER WARNING: other thing"] + SUMMARY)

        self.assertEqual(status, 0)
        self.assertTrue("1:WARNING: odd thing" in printed)
        self.assertTrue("2:USER WARNING: other thing" in printed)

    def test_each_error_kind_fails(self):
        for kind in ("ERROR", "SCRIPT ERROR", "USER ERROR"):
            with self.subTest(kind=kind):
                self.assertEqual(len(errors_of(f"{kind}: broke")), 1)

    def test_an_indented_or_embedded_error_word_does_not_fail(self):
        self.assertEqual(errors_of("  ERROR: indented", "an ERROR: embedded"), [])


class FailsOnOrphans(unittest.TestCase):
    def test_a_per_test_orphan_count_fails_and_hides_the_summary(self):
        status, printed = run(SUMMARY + [ORPHANS])

        self.assertEqual(status, 1)
        self.assertTrue(f"{len(SUMMARY) + 1}:{ORPHANS}" in printed)
        self.assertFalse("All tests passed" in printed)

    def test_zero_orphans_pass(self):
        status, _ = run(["    0 Orphans"] + SUMMARY)

        self.assertEqual(status, 0)

    def test_ten_orphans_fail(self):
        status, _ = run(["    10 Orphans"])

        self.assertEqual(status, 1)


class ShapesTheReport(unittest.TestCase):
    def test_plain_report_ends_each_group_with_a_gate_line(self):
        _, printed = run(["ERROR: broke"])

        self.assertEqual(printed, "1:ERROR: broke\nci gate: Errors in test output\n")

    def test_github_report_leads_each_group_with_an_annotation(self):
        _, printed = run(["WARNING: odd", "ERROR: broke", ORPHANS], github=True)

        self.assertEqual(
            printed.splitlines(),
            [
                "::warning::Warnings in test output (non-blocking)",
                "1:WARNING: odd",
                "::error::Errors in test output",
                "2:ERROR: broke",
                "::error::Per-test orphans detected (nodes left in the tree)",
                f"3:{ORPHANS}",
            ],
        )

    def test_a_long_group_is_capped_with_a_count_of_the_rest(self):
        _, printed = run(["ERROR: broke"] * (gate.MAX_LINES_SHOWN + 5))

        self.assertTrue("... and 5 more" in printed)
        self.assertEqual(printed.count("ERROR: broke"), gate.MAX_LINES_SHOWN)


class ReadsOutput(unittest.TestCase):
    def test_colour_codes_are_stripped_before_matching(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "out.txt"
            path.write_text("\x1b[31mERROR: broke\x1b[0m\n\x1b[1mTests     3\x1b[0m\n", encoding="utf-8")

            self.assertEqual(gate.read_lines(path), ["ERROR: broke", "Tests     3"])

    def test_non_utf8_stdin_is_read_with_replacement_characters(self):
        stdin = io.TextIOWrapper(io.BytesIO(b"Tests 1\n\xff\xfe bad\n"))

        with mock.patch.object(gate.sys, "stdin", stdin):
            lines = gate.read_lines(None)

        self.assertEqual(lines, ["Tests 1", "\ufffd\ufffd bad"])

    def test_a_missing_file_is_reported_and_fails(self):
        with contextlib.redirect_stderr(io.StringIO()) as problem:
            status = gate.main(["/nonexistent/zz_gut_output.txt"])

        self.assertEqual(status, 2)
        self.assertTrue("cannot read test output" in problem.getvalue())


class WritesStepSummary(unittest.TestCase):
    def write(self, lines):
        with tempfile.TemporaryDirectory() as directory:
            destination = Path(directory) / "summary.md"
            gate.write_step_summary(lines, destination)

            return destination.read_text(encoding="utf-8")

    def test_summary_lines_go_in_a_fenced_block(self):
        self.assertEqual(
            self.write(["noise", "Tests     3"]),
            "## Run Tests Summary\n```\nTests     3\n```\n",
        )

    def test_no_summary_lines_says_so(self):
        self.assertTrue(gate.NO_SUMMARY_TEXT in self.write(["noise"]))

    def test_a_missing_summary_destination_fails_loudly(self):
        with (
            mock.patch.dict(gate.os.environ, clear=True),
            contextlib.redirect_stderr(io.StringIO()) as problem,
        ):
            status = gate.main(["--step-summary", "/nonexistent/zz_gut_output.txt"])

        self.assertEqual(status, 2)
        self.assertTrue("GITHUB_STEP_SUMMARY is not set" in problem.getvalue())


if __name__ == "__main__":
    unittest.main()
