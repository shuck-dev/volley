import sys
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "fixing"))

import patch

GAME_FILE = "scripts/items/ball.gd"
TEST_FILE = "tests/unit/ball/test_ball.gd"


class PatchTests(unittest.TestCase):
    def test_patch_is_accepted_when_it_changes_test_and_game_file(self) -> None:
        self.assertEqual(patch.refusal_reasons([GAME_FILE, TEST_FILE], "a clean patch"), [])

    def test_patch_is_refused_when_it_leaves_editable_folders(self) -> None:
        for path in (".github/workflows/bug-bot.yml", ".ci/run_gut.sh", "project.godot", "tests/hooks/pre_run.gd", "scripts_other/a.gd"):
            with self.subTest(path):
                reasons = patch.refusal_reasons([GAME_FILE, TEST_FILE, path], "a clean patch")

                self.assertEqual(reasons, [f"it changes files outside the editable folders ({path})"])

    def test_patch_is_refused_when_test_or_fix_is_missing(self) -> None:
        self.assertEqual(patch.refusal_reasons([GAME_FILE], ""), ["it changes no test"])
        self.assertEqual(patch.refusal_reasons([TEST_FILE], ""), ["it changes no game file"])

    def test_patch_is_refused_when_it_holds_token(self) -> None:
        reasons = patch.refusal_reasons([GAME_FILE, TEST_FILE], "+const KEY = 'sk-ant-invented'")

        self.assertEqual(reasons, ["it holds something that looks like a secret"])


if __name__ == "__main__":
    unittest.main()
