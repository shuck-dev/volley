import contextlib
import io
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "account"))
sys.path.insert(0, str(SCRIPTS / "fixing"))

import stages
import start_over
import workspace_edits


class StartOverTests(unittest.TestCase):
    def setUp(self) -> None:
        # A commit hook exports GIT_DIR and its index, which would point these commands at the real repository.
        clean = {name: value for name, value in os.environ.items() if not name.startswith("GIT_")}
        self.enterContext(mock.patch.dict(os.environ, clean, clear=True))
        self.workspace = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.enterContext(contextlib.chdir(self.workspace))

        for editable in stages.EDITABLE_FOLDERS:
            Path(editable).mkdir(parents=True)
            Path(editable, "kept.gd").write_text("var kept: int = 1\n")

        identity = ("-c", "user.name=Test", "-c", "user.email=test@example.test")

        for arguments in (
            ("init", "--quiet"),
            ("add", "--all"),
            ("commit", "--quiet", "--message", "start"),
        ):
            workspace_edits.run("git", *identity, *arguments, folder=self.workspace)

    def start_over(self):
        with contextlib.redirect_stdout(io.StringIO()):
            return start_over.main()

    def test_added_changed_and_removed_files_go_back_to_last_commit(self) -> None:
        Path("scripts/kept.gd").write_text("var kept: int = 2\n")
        Path("tests/unit/deep").mkdir()
        Path("tests/unit/deep/added.gd").write_text("var added: int = 3\n")
        Path("scenes/kept.gd").unlink()

        self.start_over()

        self.assertEqual(Path("scripts/kept.gd").read_text(), "var kept: int = 1\n")
        self.assertFalse(Path("tests/unit/deep").exists())
        self.assertEqual(Path("scenes/kept.gd").read_text(), "var kept: int = 1\n")

    def test_file_outside_editable_folders_stays(self) -> None:
        Path("outside.txt").write_text("stays")

        self.start_over()

        self.assertEqual(Path("outside.txt").read_text(), "stays")


if __name__ == "__main__":
    unittest.main()
