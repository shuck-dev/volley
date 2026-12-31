import contextlib
import json
import os
import re
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "fixing"))

import open_pull_request
import patch

PICK = {"id": "uuid-1", "identifier": "SH-1", "title": "Ball Sticks to the Wall", "github_issue": 12}
RUN_URL = "https://example.test/run/1"


class TextTests(unittest.TestCase):
    def test_branch_carries_issue_number_and_title(self) -> None:
        self.assertEqual(open_pull_request.branch_name(PICK), "bug/12-ball-sticks-to-the-wall")

    def test_title_uses_change_when_it_is_plain_and_short(self) -> None:
        self.assertEqual(open_pull_request.commit_subject(PICK, "free the ball from the wall"), "fix: free the ball from the wall")

    def test_title_falls_back_to_issue_title_when_change_is_unsafe_or_long(self) -> None:
        for change in ("", "ping @someone", "see #4", "fixes GH-12", "two\nlines", "a" * 46):
            with self.subTest(change):
                self.assertEqual(open_pull_request.commit_subject(PICK, change), "fix: ball sticks to the wall")

    def test_body_fences_summary_and_ends_on_issue(self) -> None:
        body = open_pull_request.pull_request_body(PICK, "Thanks @someone, fixes SH-99.", RUN_URL)

        self.assertIn("```text\nThanks @someone, fixes SH 99.\n```", body)
        self.assertIn(RUN_URL, body)
        self.assertTrue(body.endswith("Closes #12.\n"))


class PublishTests(unittest.TestCase):
    def test_pushed_branch_is_deleted_when_pull_request_does_not_open(self) -> None:
        with (
            mock.patch.object(open_pull_request, "mint_installation_token", return_value="invented"),
            mock.patch.object(open_pull_request, "mask_in_log"),
            mock.patch.object(open_pull_request, "push"),
            mock.patch.object(open_pull_request, "open_draft", side_effect=RuntimeError("boom")),
            mock.patch.object(open_pull_request, "delete_branch") as delete_branch,
            self.assertRaisesRegex(RuntimeError, "boom"),
        ):
            open_pull_request.publish("1", "key", "shuck-dev/volley", "bug/5-ball", "title", "body")

        delete_branch.assert_called_once_with("invented", "shuck-dev/volley", "bug/5-ball")


class DryRunTests(unittest.TestCase):
    def setUp(self) -> None:
        # A commit hook exports GIT_DIR and its index, which would point these commands at the real repository.
        clean_environment = {name: value for name, value in os.environ.items() if not name.startswith("GIT_")}
        folder = self.enterContext(tempfile.TemporaryDirectory())
        self.records = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.summary = self.records / "summary.md"
        settings = {"DRY_RUN": "true", "RUN_URL": RUN_URL, "GITHUB_STEP_SUMMARY": str(self.summary)}

        self.enterContext(contextlib.chdir(folder))
        self.enterContext(mock.patch.dict(os.environ, {**clean_environment, **settings}, clear=True))

        for editable in patch.EDITABLE_FOLDERS:
            Path(editable).mkdir(parents=True)
            (Path(editable) / "kept.txt").write_text("before\n")

        patch.git("init", "--quiet")
        patch.git("add", "--all")
        patch.git("-c", "user.name=Test", "-c", "user.email=test@example.test", "commit", "--quiet", "--message", "start")

    def open_dry_run(self, patch_options=("--no-renames",)):
        """Turn the edits made so far into a patch, put the checkout back and run the script on it."""

        patch.git("add", "--all")
        patch_text = patch.git("diff", "--cached", "--binary", *patch_options)
        patch.git("reset", "--quiet", "--hard")

        arguments = {
            "pick.json": json.dumps(PICK),
            "run.json": json.dumps({"structured_output": {"change": "free the ball", "summary": "Wrong flag."}}),
            "fix.patch": patch_text,
        }

        for name, text in arguments.items():
            (self.records / name).write_text(text)

        with mock.patch.object(sys, "argv", ["script", *(str(self.records / name) for name in arguments)]):
            return open_pull_request.main()

    def test_commit_holds_fix_and_new_uid_but_not_proof(self) -> None:
        Path("scripts/kept.txt").write_text("after\n")
        Path("tests/unit/test_added.gd").write_text("extends GutTest\n")
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")

        code = self.open_dry_run()
        committed = patch.git("show", "--name-only", "--format=", "HEAD").split()
        author = patch.git("log", "-1", "--format=%an%n%B")

        self.assertEqual(code, 0)
        self.assertEqual(committed, ["scripts/kept.txt", "tests/unit/test_added.gd", "tests/unit/test_added.gd.uid"])
        self.assertRegex(Path("tests/unit/test_added.gd.uid").read_text(), re.compile(r"\Auid://[a-y0-8]{1,13}\n\Z"))
        self.assertTrue(author.startswith(f"{open_pull_request.BOT_NAME}\nfix: free the ball\n"))
        self.assertIn(f"Signed-off-by: {open_pull_request.BOT_NAME} <{open_pull_request.BOT_EMAIL}>", author)
        self.assertIn("nothing was pushed", self.summary.read_text())

    def test_patch_without_proof_is_refused_again(self) -> None:
        Path("scripts/kept.txt").write_text("after\n")

        with self.assertRaisesRegex(RuntimeError, "it holds no proof test"):
            self.open_dry_run()

    def test_patch_is_refused_when_it_renames_file_from_outside(self) -> None:
        Path("CODE_STYLE.md").write_text("A line long enough for git to see the rename.\n")
        patch.git("add", "--all")
        patch.git("-c", "user.name=Test", "-c", "user.email=test@example.test", "commit", "--quiet", "--message", "add")

        Path("CODE_STYLE.md").rename("scripts/moved.gd")
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")

        with self.assertRaisesRegex(RuntimeError, "outside the editable folders \\('CODE_STYLE.md'\\)"):
            self.open_dry_run(patch_options=("--find-renames",))

        self.assertFalse(Path("scripts/moved.gd").exists())

    def test_patch_is_refused_when_it_holds_link(self) -> None:
        Path("scripts/added.gd.uid").symlink_to("../elsewhere")
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")

        with self.assertRaisesRegex(RuntimeError, "it holds a link"):
            self.open_dry_run()

    def test_app_key_is_gone_from_environment_before_git_runs(self) -> None:
        Path("scripts/kept.txt").write_text("after\n")
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")
        os.environ["APP_KEY"] = "invented"

        self.open_dry_run()

        self.assertNotIn("APP_KEY", os.environ)


if __name__ == "__main__":
    unittest.main()
