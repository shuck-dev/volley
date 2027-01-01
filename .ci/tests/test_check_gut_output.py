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
FAILED_LOADING = (
    "ERROR: Failed loading resource: res://ui/theme.tres. Make sure resources have been imported."
)
ORPHANS = "    3 Orphans"
SUMMARY = [
    "Run Summary",
    "Scripts   12",
    "Tests     340",
    "Asserts   900",
    "Time      1.2s",
    "All tests passed",
]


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
    def test_gate_passes_clean_run_and_prints_summary(self):
        status, printed = run(["noise"] + SUMMARY)

        self.assertEqual(status, 0)
        self.assertTrue("Tests     340" in printed)
        self.assertFalse("noise" in printed)


class FiltersColdCacheUids(unittest.TestCase):
    def test_gate_drops_cold_uid_warning_and_paired_load_error(self):
        lines = [COLD_UID.replace("assets/ui/panel.png", "ui/theme.tres"), FAILED_LOADING]

        self.assertEqual(errors_of(*lines), [])
        self.assertEqual(warnings_of(*lines), [])

    def test_gate_fails_load_error_when_uid_warning_does_not_name_resource(self):
        self.assertEqual(errors_of(COLD_UID, FAILED_LOADING), [FAILED_LOADING])

    def test_gate_fails_load_error_when_uid_warning_follows(self):
        self.assertEqual(
            errors_of(FAILED_LOADING, COLD_UID.replace("assets/ui/panel.png", "ui/theme.tres")),
            [FAILED_LOADING],
        )


class FiltersMissingArt(unittest.TestCase):
    PARSE_ERROR = (
        "ERROR: res://ui/theme.tres:7 - Parse Error: "
        "[ext_resource] referenced non-existent resource at: "
        "res://assets/ui/panel.png"
    )

    def test_gate_passes_missing_art_reference_and_load_error(self):
        self.assertEqual(errors_of(self.PARSE_ERROR, FAILED_LOADING), [])

    def test_gate_passes_reference_to_theme_when_theme_failed_on_missing_art(self):
        scene = (
            "ERROR: res://scenes/shop.tscn:21 - Parse Error: "
            "[ext_resource] referenced non-existent resource at: "
            "res://ui/theme.tres."
        )

        self.assertEqual(errors_of(self.PARSE_ERROR, FAILED_LOADING, scene), [])

    def test_gate_fails_resource_reference_when_no_art_failure_precedes(self):
        scene = (
            "ERROR: res://scenes/shop.tscn:21 - Parse Error: "
            "[ext_resource] referenced non-existent resource at: "
            "res://ui/theme.tres."
        )

        self.assertEqual(errors_of(scene, self.PARSE_ERROR), [scene])

    def test_gate_passes_media_load_error(self):
        for extension in ("png", "wav", "svg"):
            with self.subTest(extension=extension):
                self.assertEqual(
                    errors_of(f"ERROR: Failed loading resource: res://assets/a.{extension}."), []
                )

    def test_gate_fails_missing_scene_reference(self):
        line = (
            "ERROR: res://levels/a.tscn:4 - Parse Error: "
            "[ext_resource] referenced non-existent resource at: "
            "res://levels/b.tscn"
        )

        self.assertEqual(errors_of(line), [line])

    def test_gate_fails_missing_media_reference_outside_assets(self):
        line = self.PARSE_ERROR.replace("res://assets/ui", "res://tests/ui")

        self.assertEqual(errors_of(line), [line])


class FiltersMissingImportedAudio(unittest.TestCase):
    def test_gate_passes_both_audio_errors_when_audio_file_has_no_import(self):
        path = "res://.godot/imported/hit.wav-0123abcdef.sample"

        self.assertEqual(
            errors_of(
                f"ERROR: Cannot open file '{path}'.", f"ERROR: Failed loading resource: {path}."
            ),
            [],
        )

    def test_gate_fails_load_error_for_imported_non_audio_file(self):
        line = "ERROR: Failed loading resource: res://.godot/imported/ball.tscn-0123abcdef.scn."

        self.assertEqual(errors_of(line), [line])


class ReportsOtherLines(unittest.TestCase):
    def test_gate_reports_warnings_and_passes(self):
        status, printed = run(["WARNING: odd thing", "USER WARNING: other thing"] + SUMMARY)

        self.assertEqual(status, 0)
        self.assertTrue("1:WARNING: odd thing" in printed)
        self.assertTrue("2:USER WARNING: other thing" in printed)

    def test_each_error_kind_fails(self):
        for kind in ("ERROR", "SCRIPT ERROR", "USER ERROR"):
            with self.subTest(kind=kind):
                self.assertEqual(len(errors_of(f"{kind}: broke")), 1)

    def test_indented_or_embedded_error_word_does_not_fail(self):
        self.assertEqual(errors_of("  ERROR: indented", "an ERROR: embedded"), [])


class FailsOnOrphans(unittest.TestCase):
    def test_gate_fails_and_hides_summary_when_test_leaves_orphans(self):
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
    def test_plain_report_ends_each_group_with_gate_line(self):
        _, printed = run(["ERROR: broke"])

        self.assertEqual(printed, "1:ERROR: broke\nci gate: Errors in test output\n")

    def test_github_report_leads_each_group_with_annotation(self):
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

    def test_report_caps_long_group_and_counts_rest(self):
        _, printed = run(["ERROR: broke"] * (gate.MAX_LINES_SHOWN + 5))

        self.assertTrue("... and 5 more" in printed)
        self.assertEqual(printed.count("ERROR: broke"), gate.MAX_LINES_SHOWN)


class ReadsOutput(unittest.TestCase):
    def test_gate_strips_colour_codes_when_reading_file(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "out.txt"
            path.write_text(
                "\x1b[31mERROR: broke\x1b[0m\n\x1b[1mTests     3\x1b[0m\n", encoding="utf-8"
            )

            self.assertEqual(gate.read_lines(path), ["ERROR: broke", "Tests     3"])

    def test_gate_replaces_invalid_bytes_when_reading_stdin(self):
        stdin = io.TextIOWrapper(io.BytesIO(b"Tests 1\n\xff\xfe bad\n"))

        with mock.patch.object(gate.sys, "stdin", stdin):
            lines = gate.read_lines(None)

        self.assertEqual(lines, ["Tests 1", "\ufffd\ufffd bad"])

    def test_gate_fails_and_reports_missing_file(self):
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

    def test_step_summary_puts_summary_lines_in_fenced_block(self):
        self.assertEqual(
            self.write(["noise", "Tests     3"]),
            "## Run Tests Summary\n```\nTests     3\n```\n",
        )

    def test_step_summary_says_when_there_are_no_summary_lines(self):
        self.assertTrue(gate.NO_SUMMARY_TEXT in self.write(["noise"]))

    def test_step_summary_fails_and_reports_when_destination_is_unset(self):
        with (
            mock.patch.dict(gate.os.environ, clear=True),
            contextlib.redirect_stderr(io.StringIO()) as problem,
        ):
            status = gate.main(["--step-summary", "/nonexistent/zz_gut_output.txt"])

        self.assertEqual(status, 2)
        self.assertTrue("GITHUB_STEP_SUMMARY is not set" in problem.getvalue())


if __name__ == "__main__":
    unittest.main()
