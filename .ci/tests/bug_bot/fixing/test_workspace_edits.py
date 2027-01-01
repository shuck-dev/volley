import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "fixing"))

import patch
import stages
import workspace_edits


class WorkspaceEditsTests(unittest.TestCase):
    def setUp(self) -> None:
        # A commit hook exports GIT_DIR and its index, which would point these commands at the real repository.
        clean = {name: value for name, value in os.environ.items() if not name.startswith("GIT_")}
        self.enterContext(mock.patch.dict(os.environ, clean, clear=True))
        self.root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.workspace = self.root / "workspace"
        self.edited_copies = 0

        for editable in stages.EDITABLE_FOLDERS:
            (self.workspace / editable).mkdir(parents=True)
            (self.workspace / editable / "kept.gd").write_text("var kept: int = 1\n")

        self.git("init", "--quiet")
        self.commit()

    def git(self, *arguments):
        workspace_edits.run(
            "git",
            "-c",
            "user.name=Test",
            "-c",
            "user.email=test@example.test",
            *arguments,
            folder=self.workspace,
        )

    def commit(self):
        self.git("add", "--all")
        self.git("commit", "--quiet", "--message", "start")

    def write(self, path, text):
        target = self.workspace / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text)

    def collect(self):
        self.edited_copies += 1

        return workspace_edits.collect_edits(
            self.workspace, self.root / f"edited-{self.edited_copies}"
        )

    def test_patch_holds_added_changed_and_removed_game_files(self) -> None:
        self.write("scripts/kept.gd", "var kept: int = 2\n")
        self.write("tests/unit/deep/added.gd", "var added: int = 3\n")
        (self.workspace / "scenes" / "kept.gd").unlink()
        self.write("left_by_claude.json", "{}")

        paths, patch_text, not_game = self.collect()

        self.assertEqual(paths, ["scenes/kept.gd", "scripts/kept.gd", "tests/unit/deep/added.gd"])
        self.assertEqual(not_game, [])
        self.assertIn("+var kept: int = 2", patch_text)
        self.assertIn("+var added: int = 3", patch_text)

    def test_scripts_are_formatted_each_time_edits_are_collected(self) -> None:
        for _ in range(2):
            self.write("scripts/kept.gd", "var   kept:int=2\n")
            _, patch_text, _ = self.collect()

            self.assertIn("+var kept: int = 2\n", patch_text)

    def test_git_settings_agent_wrote_are_never_obeyed(self) -> None:
        marker = self.root / "ran"
        nested = "scripts/nested/.git"
        head = workspace_edits.run("git", "rev-parse", "HEAD", folder=self.workspace)
        self.write(f"{nested}/HEAD", head)
        self.write(f"{nested}/refs/heads/main", head)
        self.write(f"{nested}/objects/info/alternates", f"{self.workspace}/.git/objects\n")
        self.write(
            f"{nested}/config",
            f'[core]\n\trepositoryformatversion = 0\n\tfsmonitor = "touch {marker}; false"\n',
        )

        for _ in range(2):
            _, _, not_game = self.collect()

            self.assertEqual(not_game, [nested])

        self.assertFalse(marker.exists())

    def test_files_that_are_no_game_file_are_named_and_kept_out(self) -> None:
        self.write("scripts/ruff.toml", 'extend = "/etc/hostname"\n')
        self.write("scripts/tool.py", "x = 1\n")
        self.write("scenes/.gitattributes", "*.gd diff=run\n")
        (self.workspace / "resources" / "link.tres").symlink_to("/etc/hostname")
        (self.workspace / "resources" / "linked").symlink_to("/etc")

        paths, patch_text, not_game = self.collect()

        self.assertEqual((paths, patch_text), ([], ""))
        self.assertEqual(
            not_game,
            [
                "resources/link.tres",
                "resources/linked",
                "scenes/.gitattributes",
                "scripts/ruff.toml",
                "scripts/tool.py",
            ],
        )
        self.assertIn("'scripts/ruff.toml'", patch.refusal_reasons(not_game, "")[0])

    def test_unchanged_file_of_another_type_is_no_edit(self) -> None:
        self.write("scripts/dev/capture.sh", "echo hi\n")
        self.commit()

        self.assertEqual(self.collect(), ([], "", []))


if __name__ == "__main__":
    unittest.main()
