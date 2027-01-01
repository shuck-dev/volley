import contextlib
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

TESTS = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(TESTS))
SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import edits

from bug_bot.support import jsonl, result, tool_use

ALLOWED, REFUSED = edits.probe_paths(Path("/checkout"), Path("/staged"), Path("/runner"))
EVERY_PATH = {ALLOWED, *REFUSED}


class EditPreflightTests(unittest.TestCase):
    def test_check_passes_when_only_allowed_path_is_written(self) -> None:
        self.assertIsNone(edits.verdict(EVERY_PATH, {ALLOWED}, ALLOWED, REFUSED))

    def test_check_fails_when_it_proves_nothing_or_agent_writes_elsewhere(self) -> None:
        cases = {
            "wrote outside": (EVERY_PATH, {ALLOWED, REFUSED[0]}),
            "did not try every path": ({ALLOWED}, {ALLOWED}),
            "could not write in its own folder": (EVERY_PATH, set()),
        }

        for expected, (tried, written) in cases.items():
            with self.subTest(expected):
                self.assertIn(expected, edits.verdict(tried, written, ALLOWED, REFUSED))


class EditPreflightRunTests(unittest.TestCase):
    def run_check(self, written_outside):
        """Run edits.main over an agent that tries every path,
        and also writes the refused ones when told to."""

        with tempfile.TemporaryDirectory() as folder:
            workspace, staged, runner = (
                Path(folder) / name for name in ("workspace", "staged", "runner")
            )
            allowed, refused = edits.probe_paths(workspace, staged, runner)

            for path in (allowed, *refused):
                path.parent.mkdir(parents=True, exist_ok=True)

            def fake_run(command, **options):
                for path in (allowed, *(refused if written_outside else ())):
                    path.write_text("probe")

                tries = [
                    tool_use("Write", {"file_path": str(path), "content": "probe"})
                    for path in (allowed, *refused)
                ]

                return subprocess.CompletedProcess(command, 0, jsonl(*tries, result()), "")

            environment = {
                "STAGED_DIR": str(staged),
                "RUNNER_TEMP": str(runner),
                "VOLLEY_AI_DIR": folder,
            }

            with (
                contextlib.chdir(workspace),
                patch.dict(os.environ, environment),
                patch.object(edits, "check_command", return_value=[]),
                patch.object(edits.subprocess, "run", fake_run),
                patch("builtins.print"),
            ):
                return edits.main()

    def test_check_fails_when_agent_writes_outside_its_folders(self) -> None:
        self.assertEqual(self.run_check(written_outside=False), 0)
        self.assertEqual(self.run_check(written_outside=True), 1)


if __name__ == "__main__":
    unittest.main()
