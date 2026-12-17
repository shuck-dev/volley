import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import check_lint_tool_versions as check


class ReadsPins(unittest.TestCase):
    def test_pins_skip_comments_and_blank_lines(self):
        with tempfile.TemporaryDirectory() as directory:
            pins_file = Path(directory) / "requirements-lint.txt"
            pins_file.write_text("# note\n\ngdtoolkit==4.8.0\nruff==0.17.6\n", encoding="utf-8")
            pins = check.read_pins(pins_file)

        self.assertEqual(pins, {"gdtoolkit": "4.8.0", "ruff": "0.17.6"})


class ReadsInstalledVersion(unittest.TestCase):
    def read(self, output):
        completed = subprocess.CompletedProcess(args=[], returncode=0, stdout=output, stderr="")

        with mock.patch.object(check.subprocess, "run", return_value=completed):
            return check.installed_version("tool")

    def test_each_tools_version_output_is_read(self):
        outputs = {
            "gdlint 4.8.0\n": "4.8.0",
            "ShellCheck - shell script analysis tool\nversion: 0.11.0\nlicense: GNU GPL\n": "0.11.0",
            "2.4.3+dev\n": "2.4.3",
            "ruff 0.17.6\n": "0.17.6",
        }

        for output, expected in outputs.items():
            with self.subTest(output=output):
                self.assertEqual(self.read(output), expected)

    def test_output_with_no_version_is_unreadable(self):
        self.assertIsNone(self.read("usage: tool [options]\n"))


class ReadsUnrunnableTool(unittest.TestCase):
    def test_a_tool_that_cannot_start_or_hangs_is_unreadable(self):
        failures = [OSError("exec format error"), subprocess.TimeoutExpired(cmd="tool", timeout=10)]

        for failure in failures:
            with (
                self.subTest(failure=type(failure).__name__),
                mock.patch.object(check.subprocess, "run", side_effect=failure),
            ):
                self.assertIsNone(check.installed_version("tool"))


class ComparesVersions(unittest.TestCase):
    def test_equal_versions_match(self):
        self.assertTrue(check.versions_match("4.8.0", "4.8.0"))

    def test_older_and_newer_versions_differ(self):
        self.assertFalse(check.versions_match("4.5.0", "4.8.0"))
        self.assertFalse(check.versions_match("2.4.4.dev0", "2.4.3"))

    def test_packaging_revision_of_the_pin_matches_the_binary_version(self):
        self.assertTrue(check.versions_match("0.11.0", "0.11.0.1"))

    def test_a_shorter_prefix_of_a_different_version_differs(self):
        self.assertFalse(check.versions_match("0.1", "0.11.0.1"))


class ReportsMismatches(unittest.TestCase):
    def find(self, installed, pinned="4.8.0"):
        with (
            mock.patch.object(check.shutil, "which", return_value="/bin/gdlint"),
            mock.patch.object(check, "installed_version", return_value=installed),
        ):
            return check.find_mismatches({"gdtoolkit": pinned})

    def test_matching_version_reports_nothing(self):
        self.assertEqual(self.find("4.8.0"), [])

    def test_mismatch_names_tool_both_versions_and_install_command(self):
        self.assertEqual(
            self.find("4.5.0"),
            [
                (
                    "gdlint: installed 4.5.0, CI pins 4.8.0.\n"
                    f"  Fix: install gdtoolkit==4.8.0, as CI does with: {check.INSTALL_HINT}"
                )
            ],
        )

    def test_unreadable_version_fails_closed(self):
        self.assertEqual(len(self.find(None)), 1)

    def test_pin_with_no_command_mapping_fails_when_its_command_is_absent(self):
        with mock.patch.object(check.shutil, "which", return_value=None):
            self.assertEqual(len(check.find_mismatches({"unmapped-tool": "1.0.0"})), 1)

    def test_tool_not_installed_fails_with_the_install_command(self):
        with mock.patch.object(check.shutil, "which", return_value=None):
            self.assertEqual(
                check.find_mismatches({"ruff": "0.17.6"}),
                [
                    (
                        "ruff: not installed, CI pins 0.17.6.\n"
                        f"  Fix: install ruff==0.17.6, as CI does with: {check.INSTALL_HINT}"
                    )
                ],
            )


if __name__ == "__main__":
    unittest.main()
