import contextlib
import io
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "assets"))

import check_ext_resource_uids as check


class KeepsPathsInsideProject(unittest.TestCase):
    def report_on(self, target_from):
        """Return the check's result and report for a
        scene whose resource lives outside the project."""

        # A commit hook's GIT_DIR and index would point these commands at the real repository.
        environment = {
            name: value for name, value in os.environ.items() if not name.startswith("GIT_")
        }
        self.enterContext(mock.patch.dict(os.environ, environment, clear=True))

        with tempfile.TemporaryDirectory() as folder:
            outside = Path(folder).resolve() / "outside"
            outside.write_text("outside")
            Path(f"{outside}.uid").write_text("uid://outside")
            project = Path(folder) / "project"
            project.mkdir()
            line = (
                '[ext_resource type="Script" uid="uid://declared" '
                f'path="res://{target_from(outside)}" id="1"]\n'
            )
            (project / "scene.tscn").write_text(line)
            subprocess.run(["git", "init", "-q"], cwd=project, check=True)
            subprocess.run(["git", "add", "scene.tscn"], cwd=project, check=True)
            self.addCleanup(os.chdir, os.getcwd())
            os.chdir(project)
            report = io.StringIO()

            with contextlib.redirect_stderr(report):
                result = check.main()

        return result, report.getvalue()

    def test_absolute_path_fails_without_quoting_file_outside_project(self):
        result, report = self.report_on(lambda outside: outside)

        self.assertEqual(result, 1)
        self.assertNotIn("uid://outside", report)

    def test_parent_path_fails_without_quoting_file_outside_project(self):
        result, report = self.report_on(lambda outside: f"../{outside.name}")

        self.assertEqual(result, 1)
        self.assertNotIn("uid://outside", report)


if __name__ == "__main__":
    unittest.main()
