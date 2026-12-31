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
sys.path.insert(0, str(SCRIPTS / "claiming"))
sys.path.insert(0, str(SCRIPTS.parents[1] / "scripts" / "clients"))

import issue_state
import report
import run_record
import selection


class ReportTests(unittest.TestCase):
    def test_usage_reads_as_one_line(self) -> None:
        usage = {"input_tokens": 2, "cache_creation_input_tokens": 14282, "output_tokens": 8}

        self.assertEqual(report.usage_line(usage), "2 input, 14282 cache written, 0 cache read, 8 output tokens")

    def test_model_text_is_fenced_capped_and_cannot_close_fence(self) -> None:
        body = report.fenced("![x](http://example.test) ```` " + "a" * 5000)

        self.assertTrue(body.startswith("`````text\n"))
        self.assertTrue(body.endswith("\n`````"))
        self.assertIn("[cut]", body)
        self.assertTrue(len(body) < run_record.TEXT_LIMIT + 40)

    def test_missing_answer_is_not_reported_as_budget_stop(self) -> None:
        body = report.diagnosis_body({"structured_output": None, "subtype": "success", "partial_text": "Notes"})

        self.assertIn("without a structured answer", body)
        self.assertNotIn("budget", body)

    def run_report(self, dry_run, records, write_error=None, drop=(), stage_result="success", move_error=None, current=None, title="Ball sticks", run_fields=None, pull_request="", first_attempt=None, second_owed=False, open_result="skipped", claim_error=None, limit_spent=False):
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
                        "location": "scripts/ball.gd:42", "headless_reproducible": True, "outcome": "diagnosis",
                    },
                    "subtype": "success", "billable_tokens": 1, "first_turn_usage": {}, "partial_text": "",
                    "failed": False, "withheld": False, **(run_fields or {}),
                }))

            if first_attempt:
                attempt = Path(folder) / "first"
                attempt.mkdir()
                (attempt / "run.json").write_text(json.dumps(first_attempt))
                (attempt / "verdict.txt").write_text("The attempt left no patch.")

            for name in drop:
                (Path(folder) / name).unlink()

            if limit_spent:
                (Path(folder) / "limit-spent").touch()

            environment = {
                "GITHUB_STEP_SUMMARY": str(summary),
                "PICK_FILE": str(pick_file),
                "RUN_FILE": str(run_file),
                "ATTEMPTS_DIR": folder,
                "DRY_RUN": "true" if dry_run else "false",
                "STAGE_RESULT": stage_result,
                "SECOND_OWED": str(second_owed).lower(),
                "OPEN_RESULT": open_result,
                "LINEAR_API_KEY": "key",
                "PULL_REQUEST": pull_request,
                "RUN_URL": "https://example.test/run/1",
                "LIMIT_SPENT_FILE": str(Path(folder) / "limit-spent"),
            }

            with patch.dict(os.environ, environment), patch.object(report, "record_broken_run", return_value="counted") as self.record_broken_run, patch.object(report, "clear_broken_runs") as self.clear_broken_runs, patch.object(report, "write_document", side_effect=write_error) as write_document, patch.object(report, "move_issue", side_effect=move_error) as move_issue, patch.object(report, "read_issue", return_value=current or (selection.DISPATCHED_STATE_ID, None)), patch.object(report, "clear_claims", side_effect=claim_error) as self.clear_claims:
                self.move_issue = move_issue

                try:
                    code = report.main()
                except RuntimeError as error:
                    code, self.raised = None, error

            return code, summary.read_text(), write_document

    def test_dry_run_still_writes_summary_when_both_records_are_missing(self) -> None:
        code, summary, _ = self.run_report(dry_run=True, records=False)

        self.assertEqual(code, 0)
        self.assertIn("no run record", summary)

    def test_report_names_both_files_when_both_records_are_missing(self) -> None:
        _, summary, _ = self.run_report(dry_run=True, records=False)

        self.assertIn("Missing: pick.json, run.json.", summary)

    def test_report_names_only_missing_file(self) -> None:
        _, summary, _ = self.run_report(dry_run=True, records=True, drop=("run.json",))

        self.assertIn("Missing: run.json.", summary)

    def test_real_run_fails_and_writes_no_document_when_records_are_missing(self) -> None:
        code, _, write_document = self.run_report(dry_run=False, records=False)

        self.assertEqual(code, 1)
        write_document.assert_not_called()

    def test_dry_run_writes_no_document(self) -> None:
        code, summary, write_document = self.run_report(dry_run=True, records=True)

        self.assertEqual(code, 0)
        self.assertIn("no Linear document was written", summary)
        write_document.assert_not_called()

    def test_failed_document_write_is_reported_and_raised(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True, write_error=RuntimeError("boom"))

        self.assertIsNotNone(self.raised)
        self.assertIn("Linear document write failed", summary)
        self.assertNotIn("Linear document written", summary)

    def test_written_document_is_reported_when_write_returns(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True)

        self.assertIn("Linear document written", summary)

    def test_real_run_returns_bug_to_prior_state_when_run_record_is_missing(self) -> None:
        code, summary, _ = self.run_report(dry_run=False, records=True, drop=("run.json",))

        self.assertEqual(code, 1)
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")
        self.assertIn("went back to its prior state", summary)

    def test_outage_or_usage_limit_leaves_no_document_and_returns_bug(self) -> None:
        for subtype in ("success", "error_during_execution"):
            with self.subTest(subtype):
                run_fields = {"failed": True, "subtype": subtype, "structured_output": None}
                code, summary, write_document = self.run_report(dry_run=False, records=True, stage_result="failure", run_fields=run_fields)

                self.assertEqual(code, 1)
                write_document.assert_not_called()
                self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")
                self.assertIn("no document was written", summary)

    def test_fix_cut_short_leaves_no_document_and_returns_bug(self) -> None:
        output = {"outcome": "hand_off", "headless_reproducible": True, "summary": "", "reproduction": "", "location": ""}
        outage = {"structured_output": None, "failed": True, "subtype": "success", "withheld": False}

        for name, first_attempt in {"no attempt": None, "outage": outage}.items():
            with self.subTest(name):
                code, _, write_document = self.run_report(
                    dry_run=False, records=True, run_fields={"structured_output": output}, first_attempt=first_attempt
                )

                self.assertEqual(code, 1)
                write_document.assert_not_called()
                self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")

    def test_bug_can_be_picked_again_when_owed_second_attempt_never_ran(self) -> None:
        output = {"outcome": "hand_off", "headless_reproducible": True, "summary": "", "reproduction": "", "location": ""}
        first_attempt = {
            "structured_output": {"outcome": "fixed", "summary": "", "expected_failure": ""},
            "failed": False, "subtype": "success", "withheld": False, "billable_tokens": 1,
        }

        code, _, write_document = self.run_report(
            dry_run=False, records=True, run_fields={"structured_output": output}, first_attempt=first_attempt,
            second_owed=True,
        )

        self.assertEqual(code, 1)
        write_document.assert_not_called()
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")

    def test_failed_fix_leaves_document_with_its_attempt_and_returns_bug(self) -> None:
        output = {"outcome": "hand_off", "headless_reproducible": True, "summary": "", "reproduction": "", "location": ""}
        first_attempt = {
            "structured_output": {"outcome": "gave_up", "summary": "It needs a design decision."},
            "failed": False, "subtype": "success", "withheld": False, "billable_tokens": 1,
        }

        code, _, write_document = self.run_report(
            dry_run=False, records=True, run_fields={"structured_output": output}, first_attempt=first_attempt
        )

        self.assertEqual(code, 0)
        self.assertIn("It needs a design decision.", write_document.call_args.args[4])
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")

    def test_bug_can_be_picked_again_when_pull_request_fails_to_open(self) -> None:
        code, _, write_document = self.run_report(dry_run=False, records=True, open_result="failure")

        self.assertEqual(code, 1)
        write_document.assert_not_called()
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")

    def test_claim_goes_once_bug_is_returned_linked_or_left_to_person(self) -> None:
        cases = {
            "returned": {},
            "linked": {"pull_request": "https://github.com/shuck-dev/volley/pull/9"},
            "left to a person": {"current": (selection.READY_STATE_ID, None)},
        }

        for name, options in cases.items():
            with self.subTest(name), patch.object(report, "link_pull_request"):
                self.run_report(dry_run=False, records=True, **options)

                self.clear_claims.assert_called_once_with("key", "uuid-1")

    def test_claim_stays_for_next_run_when_bug_could_not_be_returned(self) -> None:
        self.run_report(dry_run=False, records=True, move_error=RuntimeError("boom"))

        self.assertIsNotNone(self.raised)
        self.clear_claims.assert_not_called()

    def test_run_still_passes_when_claim_cannot_be_removed(self) -> None:
        code, summary, _ = self.run_report(dry_run=False, records=True, claim_error=RuntimeError("boom"))

        self.assertEqual(code, 0)
        self.assertIn("the next run removes it", summary)

    def test_failed_diagnosis_leaves_document_and_returns_bug(self) -> None:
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

    def test_secret_found_only_by_report_fails_run(self) -> None:
        code, summary, write_document = self.run_report(dry_run=False, records=True, title="Leak sk-ant-invented")

        self.assertEqual(code, 1)
        write_document.assert_called_once()
        self.assertNotIn("sk-ant-invented", summary)

    def test_dry_run_that_withholds_text_fails(self) -> None:
        code, summary, write_document = self.run_report(dry_run=True, records=True, title="Leak sk-ant-invented")

        self.assertEqual(code, 1)
        self.assertIn(report.WITHHELD_NOTE, summary)
        write_document.assert_not_called()

    def test_report_does_not_move_bug_when_person_changed_state(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True, stage_result="failure", current=(selection.READY_STATE_ID, None))

        self.move_issue.assert_not_called()
        self.assertIn("changed by a person", summary)

    def test_report_does_not_move_bug_when_person_is_assigned(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True, stage_result="failure", current=(selection.DISPATCHED_STATE_ID, "user-1"))

        self.move_issue.assert_not_called()
        self.assertIn("changed by a person", summary)

    def test_run_that_breaks_is_counted_with_its_link(self) -> None:
        cases = {"no run record": {"drop": ("run.json",)}, "pull request failed to open": {"open_result": "failure"}}

        for name, options in cases.items():
            with self.subTest(name):
                self.run_report(dry_run=False, records=True, **options)

                self.record_broken_run.assert_called_once_with("key", "uuid-1", "SH-1", "https://example.test/run/1")

    def test_run_is_not_counted_when_both_accounts_are_spent(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True, drop=("run.json",), limit_spent=True)

        self.record_broken_run.assert_not_called()
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")
        self.assertIn("does not count against the bug", summary)

    def test_broken_run_is_not_counted_when_person_has_taken_bug(self) -> None:
        cases = {"moved": (selection.READY_STATE_ID, None), "assigned": (selection.DISPATCHED_STATE_ID, "user-1")}

        for name, current in cases.items():
            with self.subTest(name):
                self.run_report(dry_run=False, records=True, drop=("run.json",), current=current)

                self.record_broken_run.assert_not_called()

    def test_finished_run_clears_count(self) -> None:
        self.run_report(dry_run=False, records=True)

        self.clear_broken_runs.assert_called_once_with("key", "uuid-1", "SH-1")
        self.record_broken_run.assert_not_called()

    def test_count_is_unchanged_on_dry_run(self) -> None:
        self.run_report(dry_run=True, records=True)

        self.record_broken_run.assert_not_called()
        self.clear_broken_runs.assert_not_called()

    def test_run_is_counted_when_document_write_fails(self) -> None:
        self.run_report(dry_run=False, records=True, write_error=RuntimeError("boom"))

        self.record_broken_run.assert_called_once_with("key", "uuid-1", "SH-1", "https://example.test/run/1")
        self.clear_broken_runs.assert_not_called()

    def test_failed_document_write_releases_bug_and_still_raises(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True, write_error=RuntimeError("boom"))

        self.assertIsNotNone(self.raised)
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")
        self.assertIn("The document write failed.", summary)

    def test_dry_run_releases_nothing(self) -> None:
        for records, stage_result in ((False, "failure"), (True, "failure")):
            self.run_report(dry_run=True, records=records, stage_result=stage_result)

            self.move_issue.assert_not_called()

    def test_bug_is_linked_and_stays_in_dispatched_when_pull_request_was_opened(self) -> None:
        address = "https://github.com/shuck-dev/volley/pull/9"

        with patch.object(report, "post_graphql", return_value={"attachmentLinkGitHubPR": {"success": True}}) as post_graphql:
            code, summary, _ = self.run_report(dry_run=False, records=True, pull_request=address)

        self.assertEqual(code, 0)
        self.assertEqual(post_graphql.call_args.args[2], {"issueId": "uuid-1", "url": address})
        self.move_issue.assert_not_called()
        self.assertIn(f"Linked {address}", summary)

    def test_failed_release_reports_bug_stays_in_dispatched_and_raises(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True, drop=("run.json",), move_error=RuntimeError("boom"))

        self.assertIsNotNone(self.raised)
        self.assertIn("It stays in Dispatched", summary)

    def test_real_run_writes_document_to_picked_issue(self) -> None:
        code, _, write_document = self.run_report(dry_run=False, records=True)

        self.assertEqual(code, 0)
        self.assertEqual(write_document.call_args.args[0], "key")
        self.assertEqual(write_document.call_args.args[1]["id"], "uuid-1")


class DocumentTests(unittest.TestCase):
    def test_written_document_is_skipped_by_picker(self) -> None:
        run = {"structured_output": None, "subtype": "success", "partial_text": "Notes", "withheld": False}
        pick = {"id": "uuid-1", "identifier": "SH-1", "title": "Ball sticks"}

        with patch.object(issue_state, "post_graphql", return_value={"documentCreate": {"success": True}}) as post_graphql:
            report.write_document("key", pick, run, "https://example.test/run/1", "")

        sent = post_graphql.call_args.args[2]["input"]
        self.assertEqual(sent["issueId"], "uuid-1")
        self.assertTrue(sent["title"].endswith(selection.BOT_DOCUMENT_SUFFIX))

    def test_document_holds_location_summary_reproduction_stop_reason_and_run_link(self) -> None:
        output = {
            "summary": "Wrong flag.", "reproduction": "Throw twice.",
            "location": "scripts/ball.gd:42", "headless_reproducible": True,
        }
        run = {"structured_output": output, "subtype": "success", "partial_text": "", "withheld": False}

        body = report.document_body({"title": "Ball sticks"}, run, "https://example.test/run/1", "")

        self.assertIn("scripts/ball.gd:42", body)
        self.assertIn("A headless test can reproduce it.", body)
        self.assertIn("Wrong flag.", body)
        self.assertIn("Throw twice.", body)
        self.assertIn("Stop reason: success.", body)
        self.assertIn("[Bug bot run](https://example.test/run/1)", body)


if __name__ == "__main__":
    unittest.main()
