import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "fixing"))

import attempts
import patch

FIXED = {
    "outcome": "fixed",
    "summary": "The slot took the press.",
    "expected_failure": "assert_true(picked_up)",
}
GAVE_UP = {"outcome": "gave_up", "summary": "It needs a design decision.", "expected_failure": ""}


def make_run(output=FIXED, **overrides):
    return {
        "structured_output": output,
        "partial_text": "",
        "subtype": "success",
        "failed": False,
        "withheld": False,
        "billable_tokens": 1,
        **overrides,
    }


class PatchOutcomeTests(unittest.TestCase):
    def collect(self, run, refusals=()):
        """Run patch.main on a run record, returning its exit code,
        its two outputs and the verdict it left."""

        with tempfile.TemporaryDirectory() as folder:
            fix = Path(folder) / "fix"
            fix.mkdir()
            output_file = Path(folder) / "output.txt"

            if run is not None:
                (fix / "run.json").write_text(json.dumps(run))

            environment = {
                "GITHUB_STEP_SUMMARY": str(Path(folder) / "summary.md"),
                "GITHUB_OUTPUT": str(output_file),
            }

            with (
                mock.patch.dict(os.environ, environment),
                mock.patch.object(sys, "argv", ["patch.py", str(fix)]),
                mock.patch.object(patch, "collect_edits", return_value=([], "a patch", [])),
                mock.patch.object(patch, "refusal_reasons", return_value=list(refusals)),
            ):
                code = patch.main()

            verdict = fix / "verdict.txt"

            return (
                code,
                output_file.read_text().split(),
                verdict.read_text() if verdict.exists() else None,
            )

    def test_usable_patch_goes_to_proof_and_leaves_no_verdict(self) -> None:
        self.assertEqual(self.collect(make_run()), (0, ["patched=true", "retry=false"], None))

    def test_attempt_with_no_usable_patch_earns_another(self) -> None:
        cases = {
            "no run record": (None, ()),
            "stopped": (make_run(None, subtype="error_max_turns"), ()),
            "no valid answer": (
                make_run(None, subtype="error_max_structured_output_retries", failed=True),
                (),
            ),
            "refused: it holds no proof test": (make_run(), ("it holds no proof test",)),
        }

        for expected, (run, refusals) in cases.items():
            with self.subTest(expected):
                code, outputs, verdict = self.collect(run, refusals)

                self.assertEqual((code, outputs), (0, ["patched=false", "retry=true"]))

                if expected != "no valid answer":
                    self.assertIn(expected, verdict)

    def test_reasoned_refusal_ends_attempts_without_failing_job(self) -> None:
        code, outputs, verdict = self.collect(make_run(GAVE_UP))

        self.assertEqual((code, outputs), (0, ["patched=false", "retry=false"]))
        self.assertIn("gave up", verdict)

    def test_outage_or_secret_fails_job_and_earns_no_other_attempt(self) -> None:
        cases = {
            "outage": (make_run(None, failed=True), ()),
            "withheld text": (make_run(None, withheld=True), ()),
            "secret in patch": (make_run(), (patch.SECRET_REASON,)),
        }

        for name, (run, refusals) in cases.items():
            with self.subTest(name):
                code, outputs, _ = self.collect(run, refusals)

                self.assertEqual((code, outputs), (1, ["patched=false", "retry=false"]))


class AttemptTextTests(unittest.TestCase):
    def write(self, folder, name, files):
        target = Path(folder) / name
        target.mkdir()

        for file_name, text in files.items():
            (target / file_name).write_text(text)

    def test_text_holds_each_attempt_with_its_patch_and_result(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            first_files = {
                "run.json": json.dumps(make_run()),
                "fix.patch": "+first change",
                "proof.txt": "Not proven. A freed ball.",
            }
            self.write(folder, "first", first_files)
            self.write(
                folder,
                "second",
                {
                    "run.json": json.dumps(make_run(GAVE_UP)),
                    "verdict.txt": "The fix stage gave up.",
                },
            )

            text = attempts.all_attempts_text(attempts.read_attempts(Path(folder)))

        first, second = text.split("## Second fix attempt")

        for expected in (
            "## First fix attempt",
            "The slot took the press.",
            "+first change",
            "A freed ball.",
        ):
            self.assertIn(expected, first)

        self.assertIn("It needs a design decision.", second)
        self.assertIn("The fix stage gave up.", second)

    def test_no_attempt_is_read_when_its_folder_is_missing_or_empty(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            self.write(folder, "second", {})

            self.assertEqual(attempts.read_attempts(Path(folder)), {})

    def test_attempt_is_cut_short_when_it_says_nothing_about_bug(self) -> None:
        tried = {"run": make_run(), "patch": "+change", "verdict": "Not proven."}

        self.assertFalse(attempts.was_cut_short(tried))
        self.assertTrue(attempts.was_cut_short({**tried, "run": None}))
        self.assertTrue(attempts.was_cut_short({**tried, "run": make_run(None, failed=True)}))
        self.assertTrue(attempts.was_cut_short({**tried, "verdict": ""}))

    def test_attempt_is_read_when_verdict_was_cut_inside_character(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            self.write(folder, "first", {})
            (Path(folder) / "first" / "proof.txt").write_bytes("Not proven é".encode()[:-1])

            attempt = attempts.read_attempt(Path(folder), "first")

        self.assertTrue(attempt["verdict"].startswith("Not proven "))


if __name__ == "__main__":
    unittest.main()
