import subprocess
import sys
import tempfile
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
    def test_script_diagnostics_and_failures_are_reported(self):
        lines = [
            "SCRIPT ERROR: Parse Error: shadowed",
            "SCRIPT WARNING: shadowed",
            'ERROR: Failed to load script "res://scripts/core/game_rules.gd" with error "Parse error".',
            "SCRIPT WARNING CHECK FAILED: res://scripts/core/game_rules.gd",
        ]

        self.assertEqual(check.diagnostics_in(lines), lines)

    def test_unrelated_engine_errors_and_warnings_are_not_reported(self):
        lines = [
            "ERROR: Failed loading resource: res://assets/lawn.png",
            "WARNING: something unrelated",
            "ERROR: Failed to load script \"res://addons/gut/gut.gd\" with error \"Parse error\".",
            "USER ERROR: noise",
            "USER WARNING: noise",
        ]

        self.assertEqual(check.diagnostics_in(lines), [])

    def test_an_indented_or_embedded_kind_is_not_reported(self):
        self.assertEqual(check.diagnostics_in(["  ERROR: indented", "an ERROR: embedded"]), [])

    def test_colour_codes_are_stripped(self):
        self.assertEqual(check.strip_colour("\x1b[31mERROR: broke\x1b[0m"), "ERROR: broke")


class PassesCleanRun(unittest.TestCase):
    def test_server_banner_and_godot_exit_zero_pass(self):
        result = completed("Godot Engine v4.7.2.stable - https://godotengine.org\n")

        self.assertEqual(run_check(result=result), [])

    def test_missing_lfs_resource_errors_pass(self):
        result = completed(
            "ERROR: Failed loading resource: res://assets/backgrounds/garden/lawn.png\n"
            "ERROR: Failed loading resource: res://assets/audio/hit.ogg\n"
        )

        self.assertEqual(run_check(result=result), [])


class FailsOnProblem(unittest.TestCase):
    def test_script_error_line_fails_even_with_exit_zero(self):
        result = completed("SCRIPT ERROR: Parse Error: shadowed\n")
        output = run_check(result=result)

        self.assertEqual(output, ["SCRIPT ERROR: Parse Error: shadowed"])

    def test_only_diagnostic_lines_are_reported(self):
        result = completed(
            "Godot Engine v4.7.2.stable - https://godotengine.org\n"
            "ERROR: Failed loading resource: res://assets/lawn.png\n"
            "SCRIPT ERROR: Parse Error: shadowed\n"
            'ERROR: Failed to load script "res://scripts/core/game_rules.gd" with error "Parse error".\n'
        )
        output = run_check(result=result)

        self.assertEqual(
            output,
            [
                "SCRIPT ERROR: Parse Error: shadowed",
                'ERROR: Failed to load script "res://scripts/core/game_rules.gd" with error "Parse error".',
            ],
        )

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
    def test_loader_reads_the_committed_gdscript_file(self):
        self.assertEqual(
            check.LOADER_PATH,
            Path(check.__file__).resolve().parent / "project_script_loader.gd",
        )
        self.assertTrue(check.LOADER_PATH.is_file())

    def test_loader_scans_the_scripts_tree_and_quits_nonzero_on_failure(self):
        loader_script = check.LOADER_PATH.read_text(encoding="utf-8")

        self.assertIn('_find_scripts("res://scripts")', loader_script)
        self.assertIn("quit(1 if not failures.is_empty() else 0)", loader_script)
        self.assertIn("script.can_instantiate()", loader_script)
        self.assertIn('print("SCRIPT WARNING CHECK FAILED: ", script_path)', loader_script)


class CopiesLoaderToScratch(unittest.TestCase):
    def test_check_writes_the_loader_into_a_scratch_directory_outside_the_project(self):
        seen = {}

        def capture(godot, loader_path, environment):
            seen["path"] = loader_path
            seen["contents"] = loader_path.read_text(encoding="utf-8")

            return completed()

        with (
            mock.patch.object(check.shutil, "which", return_value="/usr/bin/godot"),
            mock.patch.object(check, "run_godot", side_effect=capture),
        ):
            check.check()

        self.assertEqual(seen["path"].name, "zz_load_project_scripts.gd")
        self.assertFalse(seen["path"].is_relative_to(check.ROOT))
        self.assertEqual(seen["contents"], check.LOADER_PATH.read_text(encoding="utf-8"))


class IsolatesUserData(unittest.TestCase):
    def test_environment_points_home_and_xdg_dirs_at_the_scratch_directory(self):
        with tempfile.TemporaryDirectory() as directory:
            environment = check.isolated_environment(directory)

            self.assertEqual(environment["HOME"], directory)
            self.assertTrue(environment["XDG_DATA_HOME"].startswith(directory))
            self.assertTrue(environment["XDG_CONFIG_HOME"].startswith(directory))
            self.assertTrue(Path(environment["XDG_DATA_HOME"]).is_dir())
            self.assertTrue(Path(environment["XDG_CONFIG_HOME"]).is_dir())

    def test_run_godot_passes_the_isolated_environment_to_the_subprocess(self):
        with tempfile.TemporaryDirectory() as directory:
            environment = check.isolated_environment(directory)
            with mock.patch.object(check.subprocess, "run", return_value=completed()) as run:
                check.run_godot("/usr/bin/godot", Path(directory) / "loader.gd", environment)

            self.assertIs(run.call_args.kwargs["env"], environment)


if __name__ == "__main__":
    unittest.main()
