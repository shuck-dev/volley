import subprocess
import sys
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from gdscript import check_script_warnings as check


def completed(output="", returncode=0):
    return subprocess.CompletedProcess(args=[], returncode=returncode, stdout=output, stderr="")


def run_check(result=None, godot="/usr/bin/godot", failure=None):
    with mock.patch.object(check.shutil, "which", return_value=godot):
        if failure is not None:
            with mock.patch.object(check, "run_godot", side_effect=failure):
                return check.check()

        with mock.patch.object(check, "run_godot", return_value=result):
            return check.check()


class FindsDiagnostics(unittest.TestCase):
    def test_each_error_and_warning_kind_is_reported(self):
        for kind in ("SCRIPT ERROR", "SCRIPT WARNING", "ERROR", "WARNING", "USER ERROR", "USER WARNING"):
            with self.subTest(kind=kind):
                self.assertEqual(check.diagnostics_in([f"{kind}: broke"]), [f"{kind}: broke"])

    def test_an_indented_or_embedded_kind_is_not_reported(self):
        self.assertEqual(check.diagnostics_in(["  ERROR: indented", "an ERROR: embedded"]), [])

    def test_colour_codes_are_stripped(self):
        self.assertEqual(check.strip_colour("\x1b[31mERROR: broke\x1b[0m"), "ERROR: broke")


class PassesCleanRun(unittest.TestCase):
    def test_server_banner_and_godot_exit_zero_pass(self):
        result = completed("Godot Engine v4.7.2.stable - https://godotengine.org\n")

        self.assertEqual(run_check(result=result), [])


class FailsOnProblem(unittest.TestCase):
    def test_script_error_line_fails_even_with_exit_zero(self):
        result = completed("SCRIPT ERROR: Parse Error: shadowed\n")
        output = run_check(result=result)

        self.assertEqual(output, ["SCRIPT ERROR: Parse Error: shadowed"])

    def test_nonzero_exit_with_no_diagnostic_line_fails(self):
        result = completed("", returncode=1)
        output = run_check(result=result)

        self.assertNotEqual(output, [])

    def test_missing_godot_fails(self):
        output = run_check(result=completed(), godot=None)

        self.assertEqual(output, ["godot is not installed"])

    def test_timeout_fails(self):
        failure = subprocess.TimeoutExpired(cmd="godot", timeout=check.GODOT_TIMEOUT_SECONDS)
        output = run_check(failure=failure)

        self.assertEqual(output, [f"godot timed out after {check.GODOT_TIMEOUT_SECONDS} seconds"])

    def test_unrunnable_godot_fails(self):
        output = run_check(failure=OSError("exec format error"))

        self.assertEqual(len(output), 1)
        self.assertTrue(output[0].startswith("godot could not run:"))


class LoaderCoversScripts(unittest.TestCase):
    def test_loader_scans_the_scripts_tree_and_quits_nonzero_on_failure(self):
        self.assertIn('_find_scripts("res://scripts")', check.LOADER_SCRIPT)
        self.assertIn("quit(1 if not failures.is_empty() else 0)", check.LOADER_SCRIPT)
        self.assertIn("script.can_instantiate()", check.LOADER_SCRIPT)


if __name__ == "__main__":
    unittest.main()
