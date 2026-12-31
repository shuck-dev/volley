import contextlib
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

GAME_FILE = "scripts/items/ball.gd"
TEST_FILE = "tests/integration/test_zz_bug_proof.gd"


class PatchTests(unittest.TestCase):
    def test_patch_is_accepted_when_it_holds_proof_and_game_file(self) -> None:
        self.assertEqual(patch.refusal_reasons([GAME_FILE, TEST_FILE], "a clean patch"), [])

    def test_patch_is_refused_when_it_leaves_editable_folders(self) -> None:
        paths = (
            ".github/workflows/bug-bot.yml", "project.godot", "tests/hooks/pre_run.gd", "scripts_other/a.gd",
            "scripts/dev/capture/capture.sh", "scripts/.gitattributes",
        )

        for path in paths:
            with self.subTest(path):
                reasons = patch.refusal_reasons([GAME_FILE, TEST_FILE, path], "a clean patch")

                self.assertEqual(reasons, [f"it changes files outside the editable folders ('{path}')"])

    def test_refused_file_name_cannot_start_workflow_command(self) -> None:
        reasons = patch.refusal_reasons([GAME_FILE, TEST_FILE, "a\n::error::fake"], "a clean patch")

        self.assertNotIn("\n", reasons[0])

    def test_patch_is_refused_when_proof_or_fix_is_missing(self) -> None:
        self.assertEqual(patch.refusal_reasons([GAME_FILE], ""), ["it holds no proof test"])
        self.assertEqual(patch.refusal_reasons([TEST_FILE], ""), ["it changes no game file"])

    def test_patch_is_refused_when_it_holds_token_binary_file_or_lfs_file(self) -> None:
        cases = {
            "+const KEY = 'sk-ant-invented'": "secret",
            "index 1..2\nGIT binary patch\nliteral 4": "binary",
            "+version https://git-lfs.github.com/spec/v1\n+oid sha256:0": "Git LFS",
        }

        for patch_text, expected in cases.items():
            with self.subTest(expected):
                reasons = patch.refusal_reasons([GAME_FILE, TEST_FILE], patch_text)

                self.assertEqual(len(reasons), 1)
                self.assertIn(expected, reasons[0])

    def test_patch_holds_new_and_changed_game_files_and_leaves_out_others(self) -> None:
        # A commit hook exports GIT_DIR and its index, which would point these commands at the real repository.
        clean_environment = {name: value for name, value in os.environ.items() if not name.startswith("GIT_")}

        with (
            tempfile.TemporaryDirectory() as folder,
            contextlib.chdir(folder),
            mock.patch.dict(os.environ, clean_environment, clear=True),
        ):
            for editable in patch.EDITABLE_FOLDERS:
                Path(editable).mkdir(parents=True)
                (Path(editable) / "kept.txt").write_text("before\n")

            patch.git("init", "--quiet")
            patch.git("add", "--all")
            patch.git("-c", "user.name=Test", "-c", "user.email=test@example.test", "commit", "--quiet", "--message", "start")

            Path("scripts/kept.txt").write_text("after\n")
            Path("tests/unit/added.txt").write_text("new\n")
            Path(".gitmodules").write_text("")

            paths, patch_text, left_out = patch.collect_edits()

        self.assertEqual(paths, ["scripts/kept.txt", "tests/unit/added.txt"])
        self.assertEqual(left_out, [".gitmodules"])
        self.assertIn("+after", patch_text)
        self.assertIn("+new", patch_text)


if __name__ == "__main__":
    unittest.main()
