import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

TESTS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TESTS))
SCRIPTS = Path(__file__).resolve().parents[3] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import report
import selection


class ReportTests(unittest.TestCase):
    def test_usage_reads_as_one_line(self) -> None:
        usage = {"input_tokens": 2, "cache_creation_input_tokens": 14282, "output_tokens": 8}

        self.assertEqual(report.usage_line(usage), "2 input, 14282 cache written, 0 cache read, 8 output tokens")

    def test_model_text_is_fenced_capped_and_cannot_close_its_fence(self) -> None:
        body = report.fenced("![x](http://example.test) ```` " + "a" * 5000)

        self.assertTrue(body.startswith("`````text\n"))
        self.assertTrue(body.endswith("\n`````"))
        self.assertIn("[cut]", body)
        self.assertTrue(len(body) < report.TEXT_LIMIT + 40)

    def test_a_missing_answer_is_not_reported_as_a_budget_stop(self) -> None:
        body = report.diagnosis_body({"structured_output": None, "subtype": "success", "partial_text": "Notes"})

        self.assertIn("without a structured answer", body)
        self.assertNotIn("budget", body)

    def test_a_diagnosis_names_the_file_and_line(self) -> None:
        output = {"location": "scripts/ball.gd:42", "summary": "Wrong flag.", "reproduction": "Throw twice.", "headless_reproducible": True}

        body = report.diagnosis_body({"structured_output": output})

        self.assertIn("scripts/ball.gd:42", body)
        self.assertIn("A headless test can reproduce it.", body)

    def run_report(self, dry_run, records, write_error=None, drop=(), stage_result="success", move_error=None, current=None, title="Ball sticks", run_fields=None):
        """Run report.main in a temporary folder, returning its exit code, summary text and document writes.

        A raised error is kept on self.raised and the exit code is None."""

        self.raised = None

        with tempfile.TemporaryDirectory() as folder:
            summary = Path(folder) / "summary.md"
            pick_file = Path(folder) / "pick.json"
            run_file = Path(folder) / "run.json"

            if records:
                pick_file.write_text(json.dumps({"id": "uuid-1", "identifier": "SH-1", "title": title, "prior_state_id": "state-ready"}))
                run_file.write_text(json.dumps({
                    "structured_output": {
                        "summary": "Wrong flag.", "reproduction": "Throw twice.",
                        "location": "scripts/ball.gd:42", "headless_reproducible": True,
                    },
                    "subtype": "success", "billable_tokens": 1, "first_turn_usage": {}, "partial_text": "",
                    "failed": False, "withheld": False, **(run_fields or {}),
                }))

            for name in drop:
                (Path(folder) / name).unlink()

            environment = {
                "GITHUB_STEP_SUMMARY": str(summary),
                "PICK_FILE": str(pick_file),
                "RUN_FILE": str(run_file),
                "DRY_RUN": "true" if dry_run else "false",
                "STAGE_RESULT": stage_result,
                "LINEAR_API_KEY": "key",
                "RUN_URL": "https://example.test/run/1",
            }

            with patch.dict(os.environ, environment), patch.object(report, "write_document", side_effect=write_error) as write_document, patch.object(report, "move_issue", side_effect=move_error) as move_issue, patch.object(report, "read_issue", return_value=current or (selection.DISPATCHED_STATE_ID, None)):
                self.move_issue = move_issue

                try:
                    code = report.main()
                except RuntimeError as error:
                    code, self.raised = None, error

            return code, summary.read_text(), write_document

    def test_a_missing_run_record_still_writes_a_summary(self) -> None:
        code, summary, _ = self.run_report(dry_run=True, records=False)

        self.assertEqual(code, 0)
        self.assertIn("no run record", summary)

    def test_the_heading_follows_dry_run(self) -> None:
        _, dry_summary, _ = self.run_report(dry_run=True, records=True)
        _, real_summary, _ = self.run_report(dry_run=False, records=True)
        _, real_missing_summary, _ = self.run_report(dry_run=False, records=False)

        self.assertTrue(dry_summary.startswith("## Dry run"))
        self.assertTrue(real_summary.startswith("## Run"))
        self.assertTrue(real_missing_summary.startswith("## Run"))

    def test_a_missing_record_names_the_file(self) -> None:
        _, summary, _ = self.run_report(dry_run=True, records=False)

        self.assertIn("Missing: pick.json, run.json.", summary)

    def test_a_missing_record_names_only_the_missing_file(self) -> None:
        _, summary, _ = self.run_report(dry_run=True, records=True, drop=("run.json",))

        self.assertIn("Missing: run.json.", summary)

    def test_a_real_run_with_no_run_record_fails(self) -> None:
        code, _, write_document = self.run_report(dry_run=False, records=False)

        self.assertEqual(code, 1)
        write_document.assert_not_called()

    def test_a_dry_run_writes_no_document(self) -> None:
        code, summary, write_document = self.run_report(dry_run=True, records=True)

        self.assertEqual(code, 0)
        self.assertIn("no Linear document was written", summary)
        write_document.assert_not_called()

    def test_a_failed_document_write_is_reported_and_raised(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True, write_error=RuntimeError("boom"))

        self.assertIsNotNone(self.raised)
        self.assertIn("Linear document write failed", summary)
        self.assertNotIn("Linear document written", summary)

    def test_a_written_document_is_reported_once_the_write_returns(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True)

        self.assertIn("Linear document written", summary)

    def test_a_real_run_with_no_run_record_returns_the_bug_to_its_prior_state(self) -> None:
        code, summary, _ = self.run_report(dry_run=False, records=True, drop=("run.json",))

        self.assertEqual(code, 1)
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")
        self.assertIn("went back to its prior state", summary)

    def test_an_outage_or_usage_limit_leaves_no_document_and_returns_the_bug(self) -> None:
        for subtype in ("success", "error_during_execution"):
            with self.subTest(subtype):
                run_fields = {"failed": True, "subtype": subtype, "structured_output": None}
                code, summary, write_document = self.run_report(dry_run=False, records=True, stage_result="failure", run_fields=run_fields)

                self.assertEqual(code, 1)
                write_document.assert_not_called()
                self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")
                self.assertIn("no document was written", summary)

    def test_a_failed_diagnosis_leaves_a_document_and_returns_the_bug(self) -> None:
        cases = {
            "no answer": {"structured_output": None},
            "no valid answer": {"structured_output": None, "failed": True, "subtype": "error_max_structured_output_retries"},
            "secret": {"structured_output": None, "withheld": True},
        }

        for name, run_fields in cases.items():
            with self.subTest(name):
                code, _, write_document = self.run_report(dry_run=False, records=True, stage_result="failure", run_fields=run_fields)

                self.assertEqual(code, 1)
                write_document.assert_called_once()
                self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")

    def test_a_secret_found_only_by_the_report_fails_the_run(self) -> None:
        code, summary, write_document = self.run_report(dry_run=False, records=True, title="Leak sk-ant-invented")

        self.assertEqual(code, 1)
        write_document.assert_called_once()
        self.assertNotIn("sk-ant-invented", summary)

    def test_a_dry_run_that_withholds_text_fails(self) -> None:
        code, summary, write_document = self.run_report(dry_run=True, records=True, title="Leak sk-ant-invented")

        self.assertEqual(code, 1)
        self.assertIn(report.WITHHELD_NOTE, summary)
        write_document.assert_not_called()

    def test_a_bug_a_person_moved_is_left_alone(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True, stage_result="failure", current=(selection.READY_STATE_ID, None))

        self.move_issue.assert_not_called()
        self.assertIn("changed by a person", summary)

    def test_a_bug_a_person_assigned_is_left_alone(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True, stage_result="failure", current=(selection.DISPATCHED_STATE_ID, "user-1"))

        self.move_issue.assert_not_called()
        self.assertIn("changed by a person", summary)

    def test_a_failed_document_write_releases_the_bug_and_still_raises(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True, write_error=RuntimeError("boom"))

        self.assertIsNotNone(self.raised)
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")
        self.assertIn("The document write failed.", summary)

    def test_a_dry_run_releases_nothing(self) -> None:
        for records, stage_result in ((False, "failure"), (True, "failure")):
            self.run_report(dry_run=True, records=records, stage_result=stage_result)

            self.move_issue.assert_not_called()

    def test_a_diagnosed_bug_goes_back_to_its_prior_state(self) -> None:
        self.run_report(dry_run=False, records=True)

        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")

    def test_a_failed_release_says_the_bug_stays_in_dispatched_and_raises(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True, drop=("run.json",), move_error=RuntimeError("boom"))

        self.assertIsNotNone(self.raised)
        self.assertIn("It stays in Dispatched", summary)

    def test_a_real_run_writes_the_document_to_the_picked_issue(self) -> None:
        code, _, write_document = self.run_report(dry_run=False, records=True)

        self.assertEqual(code, 0)
        self.assertEqual(write_document.call_args.args[0], "key")
        self.assertEqual(write_document.call_args.args[1]["id"], "uuid-1")


class DocumentTests(unittest.TestCase):
    def test_the_document_holds_location_summary_reproduction_stop_reason_and_run_link(self) -> None:
        output = {
            "summary": "Wrong flag.", "reproduction": "Throw twice.",
            "location": "scripts/ball.gd:42", "headless_reproducible": True,
        }
        run = {"structured_output": output, "subtype": "success", "partial_text": "", "withheld": False}

        body = report.document_body({"title": "Ball sticks"}, run, "https://example.test/run/1")

        self.assertIn("scripts/ball.gd:42", body)
        self.assertIn("A headless test can reproduce it.", body)
        self.assertIn("Wrong flag.", body)
        self.assertIn("Throw twice.", body)
        self.assertIn("Stop reason: success.", body)
        self.assertIn("[Bug bot run](https://example.test/run/1)", body)


if __name__ == "__main__":
    unittest.main()
