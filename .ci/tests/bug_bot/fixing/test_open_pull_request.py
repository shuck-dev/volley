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

PICK = {
    "id": "uuid-1",
    "identifier": "SH-1",
    "title": "Ball Sticks to the Wall",
    "github_issue": 12,
}
RUN_URL = "https://example.test/run/1"
HEADLINE = "Let the ball leave the wall."
BULLET = "Freed a ball that touched the wall."


class TextTests(unittest.TestCase):
    def test_branch_carries_issue_number_and_title(self) -> None:
        self.assertEqual(open_pull_request.branch_name(PICK), "bug/12-ball-sticks-to-the-wall")

    def test_title_uses_change_when_it_is_plain_and_short(self) -> None:
        self.assertEqual(
            open_pull_request.commit_subject(PICK, "free the ball from the wall"),
            "fix: free the ball from the wall",
        )

    def test_title_falls_back_to_issue_title_when_change_is_unsafe_or_long(self) -> None:
        for change in (
            "",
            "ping @someone",
            "see www.example.com",
            "see #4",
            "fixes GH-12",
            "two\nlines",
            "a" * 46,
        ):
            with self.subTest(change):
                self.assertEqual(
                    open_pull_request.commit_subject(PICK, change), "fix: ball sticks to the wall"
                )


class BodyTests(unittest.TestCase):
    def body(self, headline=HEADLINE, bullets=(BULLET,)):
        return open_pull_request.pull_request_body(PICK, headline, list(bullets), RUN_URL)

    def bullet_lines(self, body):
        return [line for line in body.split("<ins>")[0].splitlines() if line.startswith("- ")]

    def test_body_holds_headline_bullets_run_link_and_ends_on_issue(self) -> None:
        self.assertEqual(
            self.body(),
            f"{HEADLINE}\n\n- {BULLET}\n\n<ins>Notes</ins>\n"
            "- A model wrote this description and nobody has checked "
            f"it. The [bug bot run]({RUN_URL}) holds the proof."
            "\n\nCloses #12.\n",
        )

    def test_sentence_with_code_name_is_published(self) -> None:
        sentence = "Made `ShopSlot._input()` ignore the mouse, so the player's press isn't lost."

        self.assertEqual(self.bullet_lines(self.body(bullets=[sentence])), [f"- {sentence}"])

    def test_unsafe_sentence_is_left_out(self) -> None:
        unsafe = (
            "Thanked @someone.",
            "Closed #4 too.",
            "Fixes GH-12.",
            "Fixes SH-99.",
            "Read https://example.test/page.",
            "Read www.example.test for more.",
            "Read example.test for more.",
            "Added <img src=x> here.",
            "Added &commat;someone here.",
            "Added [a link](there).",
            "Added **bold** words.",
            "Added a `broken code name.",
            "Named `SH-99` in code.",
            "Named `@someone` in code.",
            "Added one line.\nCloses the other.",
            "Added a line with no full stop",
            "- Added a nested bullet.",
            f"Added {'very ' * 30}long words.",
            "",
            None,
        )

        for sentence in unsafe:
            with self.subTest(sentence):
                self.assertEqual(
                    self.bullet_lines(self.body(bullets=[sentence, BULLET])), [f"- {BULLET}"]
                )

    def test_unsafe_headline_gives_plain_body_without_bullets(self) -> None:
        for headline in ("Thanked @someone.", "", None):
            with self.subTest(headline):
                body = self.body(headline=headline)

                self.assertTrue(
                    body.startswith(f"{open_pull_request.PLAIN_HEADLINE}\n\n<ins>Notes</ins>\n")
                )
                self.assertTrue(body.endswith("Closes #12.\n"))

    def test_body_keeps_at_most_five_bullets(self) -> None:
        self.assertEqual(len(self.bullet_lines(self.body(bullets=[BULLET] * 6))), 5)

    def test_bullets_over_body_limit_are_left_out_whole(self) -> None:
        sentence = f"Added {'more ' * 27}words."

        body = self.body(bullets=[sentence] * 5)

        self.assertLessEqual(len(body), 800)
        self.assertEqual(set(self.bullet_lines(body)), {f"- {sentence}"})
        self.assertLess(len(self.bullet_lines(body)), 5)


class PublishTests(unittest.TestCase):
    def publish(self, address=None, branch_author=None, branch_committer=None, open_error=None):
        """Run publish over a stubbed GitHub, keeping the steps it took in order on self.steps."""

        self.steps = []

        def fake_github_api(token, *arguments):
            path = arguments[-1] if len(arguments) == 1 else "create"

            if "/pulls?" in path:
                return [{"html_url": address}] if address else []

            if "/matching-refs/" in path:
                longer_name = {"ref": "refs/heads/bug/5-ball-two", "object": {"sha": "other"}}

                return [
                    longer_name,
                    *(
                        [{"ref": "refs/heads/bug/5-ball", "object": {"sha": "old"}}]
                        if branch_author
                        else []
                    ),
                ]

            if "/commits/" in path:
                return {
                    "commit": {
                        "author": {"email": branch_author},
                        "committer": {"email": branch_committer or branch_author},
                    }
                }

            self.steps.append("open")

            if open_error:
                raise open_error

            return {"html_url": "https://example.test/pull/2"}

        def fake_run(command, **options):
            self.steps.append("delete" if "--delete" in command else "push")
            self.assertEqual(options["env"]["GIT_LFS_SKIP_PUSH"], "1")
            self.assertNotIn("invented", " ".join(command))
            self.assertTrue(command[-1].endswith("refs/heads/bug/5-ball"))

            return mock.Mock(returncode=0)

        with (
            mock.patch.object(
                open_pull_request, "mint_installation_token", return_value="invented"
            ),
            mock.patch.object(open_pull_request, "mask_in_log"),
            mock.patch.object(open_pull_request, "github_api", fake_github_api),
            mock.patch.object(open_pull_request.subprocess, "run", fake_run),
        ):
            return open_pull_request.publish(
                "1", "key", "shuck-dev/volley", "bug/5-ball", "title", "body"
            )

    def test_fix_is_pushed_and_opened(self) -> None:
        self.assertEqual(self.publish(), "https://example.test/pull/2")
        self.assertEqual(self.steps, ["push", "open"])

    def test_pushed_branch_is_deleted_when_pull_request_does_not_open(self) -> None:
        with self.assertRaisesRegex(RuntimeError, "boom"):
            self.publish(open_error=RuntimeError("boom"))

        self.assertEqual(self.steps, ["push", "open", "delete"])

    def test_branch_left_by_broken_run_is_replaced(self) -> None:
        self.publish(branch_author=open_pull_request.BOT_EMAIL)

        self.assertEqual(self.steps, ["delete", "push", "open"])

    def test_branch_of_person_is_not_deleted(self) -> None:
        cases = {
            "own work": {"branch_author": "someone@example.test"},
            "reworked bot commit": {
                "branch_author": open_pull_request.BOT_EMAIL,
                "branch_committer": "someone@example.test",
            },
        }

        for name, branch in cases.items():
            with self.subTest(name):
                self.publish(**branch)

                self.assertEqual(self.steps, ["push", "open"])

    def test_pull_request_already_open_is_reported_and_left_alone(self) -> None:
        self.assertEqual(
            self.publish(address="https://example.test/pull/1"), "https://example.test/pull/1"
        )
        self.assertEqual(self.steps, [])


class DryRunTests(unittest.TestCase):
    def setUp(self) -> None:
        # A commit hook's GIT_DIR and index would point these commands at the real repository.
        clean_environment = {
            name: value for name, value in os.environ.items() if not name.startswith("GIT_")
        }
        folder = self.enterContext(tempfile.TemporaryDirectory())
        self.records = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.summary = self.records / "summary.md"
        settings = {"DRY_RUN": "true", "RUN_URL": RUN_URL, "GITHUB_STEP_SUMMARY": str(self.summary)}

        self.enterContext(contextlib.chdir(folder))
        self.enterContext(
            mock.patch.dict(os.environ, {**clean_environment, **settings}, clear=True)
        )

        for editable in patch.EDITABLE_FOLDERS:
            Path(editable).mkdir(parents=True)
            (Path(editable) / "kept.gd").write_text("before\n")

        patch.git("init", "--quiet")
        patch.git("add", "--all")
        patch.git(
            "-c",
            "user.name=Test",
            "-c",
            "user.email=test@example.test",
            "commit",
            "--quiet",
            "--message",
            "start",
        )

    def open_dry_run(self, patch_options=("--no-renames",), summary="Wrong flag."):
        """Turn the edits made so far into a patch,
        put the checkout back and run the script on it."""

        patch.git("add", "--all")
        patch_text = patch.git("diff", "--cached", "--binary", *patch_options)
        patch.git("reset", "--quiet", "--hard")

        arguments = {
            "pick.json": json.dumps(PICK),
            "run.json": json.dumps(
                {
                    "structured_output": {
                        "change": "free the ball",
                        "summary": summary,
                        "headline": HEADLINE,
                        "bullets": [BULLET],
                    },
                }
            ),
            "fix.patch": patch_text,
        }

        for name, text in arguments.items():
            (self.records / name).write_text(text)

        with mock.patch.object(
            sys, "argv", ["script", *(str(self.records / name) for name in arguments)]
        ):
            return open_pull_request.main()

    def test_commit_holds_fix_and_new_uid_but_not_proof(self) -> None:
        Path("scripts/kept.gd").write_text("after\n")
        Path("tests/unit/test_added.gd").write_text("extends GutTest\n")
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")

        code = self.open_dry_run()
        committed = patch.git("show", "--name-only", "--format=", "HEAD").split()
        author = patch.git("log", "-1", "--format=%an%n%B")

        self.assertEqual(code, 0)
        self.assertEqual(
            committed,
            ["scripts/kept.gd", "tests/unit/test_added.gd", "tests/unit/test_added.gd.uid"],
        )
        self.assertRegex(
            Path("tests/unit/test_added.gd.uid").read_text(),
            re.compile(r"\Auid://[a-y0-8]{1,13}\n\Z"),
        )
        self.assertTrue(author.startswith(f"{open_pull_request.BOT_NAME}\nfix: free the ball\n"))
        self.assertIn(
            f"Signed-off-by: {open_pull_request.BOT_NAME} <{open_pull_request.BOT_EMAIL}>", author
        )
        self.assertIn("nothing was pushed", self.summary.read_text())

    def test_patch_is_refused_when_it_renames_file_from_outside(self) -> None:
        Path("CODE_STYLE.md").write_text("A line long enough for git to see the rename.\n")
        patch.git("add", "--all")
        patch.git(
            "-c",
            "user.name=Test",
            "-c",
            "user.email=test@example.test",
            "commit",
            "--quiet",
            "--message",
            "add",
        )

        Path("CODE_STYLE.md").rename("scripts/moved.gd")
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")

        with self.assertRaisesRegex(
            RuntimeError, "outside the editable folders \\('CODE_STYLE.md'\\)"
        ):
            self.open_dry_run(patch_options=("--find-renames",))

        self.assertFalse(Path("scripts/moved.gd").exists())

    def test_patch_is_refused_when_it_holds_link(self) -> None:
        Path("scripts/added.gd.uid").symlink_to("../elsewhere")
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")

        with self.assertRaisesRegex(RuntimeError, "it holds a link"):
            self.open_dry_run()

    def test_pull_request_is_refused_when_its_text_holds_secret(self) -> None:
        Path("scripts/kept.gd").write_text("after\n")
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")

        with self.assertRaisesRegex(RuntimeError, "looks like a secret"):
            self.open_dry_run(summary="Saw sk-ant-invented")

    def test_app_key_is_gone_from_environment_before_git_runs(self) -> None:
        Path("scripts/kept.gd").write_text("after\n")
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")
        os.environ["APP_KEY"] = "invented"

        self.open_dry_run()

        self.assertNotIn("APP_KEY", os.environ)


if __name__ == "__main__":
    unittest.main()
