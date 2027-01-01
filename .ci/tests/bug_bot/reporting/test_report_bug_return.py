import sys
import unittest
from pathlib import Path
from unittest.mock import patch

TESTS = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(TESTS))
SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))
sys.path.insert(0, str(SCRIPTS / "claiming"))
sys.path.insert(0, str(SCRIPTS.parents[1] / "scripts" / "clients"))

import report
import selection

from bug_bot.reporting.support import ReportRunner


class ReportBugReturnTests(ReportRunner, unittest.TestCase):
    def test_real_run_returns_bug_to_prior_state_when_run_record_is_missing(self) -> None:
        code, summary, _ = self.run_report(dry_run=False, records=True, drop=("run.json",))

        self.assertEqual(code, 1)
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")
        self.assertIn("went back to its prior state", summary)

    def test_outage_or_usage_limit_leaves_no_document_and_returns_bug(self) -> None:
        for subtype in ("success", "error_during_execution"):
            with self.subTest(subtype):
                run_fields = {"failed": True, "subtype": subtype, "structured_output": None}
                code, summary, write_document = self.run_report(
                    dry_run=False, records=True, stage_result="failure", run_fields=run_fields
                )

                self.assertEqual(code, 1)
                write_document.assert_not_called()
                self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")
                self.assertIn("no document was written", summary)

    def test_fix_cut_short_leaves_no_document_and_returns_bug(self) -> None:
        output = {
            "outcome": "hand_off",
            "headless_reproducible": True,
            "summary": "",
            "reproduction": "",
            "location": "",
        }
        outage = {
            "structured_output": None,
            "failed": True,
            "subtype": "success",
            "withheld": False,
        }

        for name, first_attempt in {"no attempt": None, "outage": outage}.items():
            with self.subTest(name):
                code, _, write_document = self.run_report(
                    dry_run=False,
                    records=True,
                    run_fields={"structured_output": output},
                    first_attempt=first_attempt,
                )

                self.assertEqual(code, 1)
                write_document.assert_not_called()
                self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")

    def test_bug_can_be_picked_again_when_owed_second_attempt_never_ran(self) -> None:
        output = {
            "outcome": "hand_off",
            "headless_reproducible": True,
            "summary": "",
            "reproduction": "",
            "location": "",
        }
        first_attempt = {
            "structured_output": {"outcome": "fixed", "summary": "", "expected_failure": ""},
            "failed": False,
            "subtype": "success",
            "withheld": False,
            "billable_tokens": 1,
        }

        code, _, write_document = self.run_report(
            dry_run=False,
            records=True,
            run_fields={"structured_output": output},
            first_attempt=first_attempt,
            second_owed=True,
        )

        self.assertEqual(code, 1)
        write_document.assert_not_called()
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")

    def test_failed_fix_leaves_document_with_its_attempt_and_returns_bug(self) -> None:
        output = {
            "outcome": "hand_off",
            "headless_reproducible": True,
            "summary": "",
            "reproduction": "",
            "location": "",
        }
        first_attempt = {
            "structured_output": {"outcome": "gave_up", "summary": "It needs a design decision."},
            "failed": False,
            "subtype": "success",
            "withheld": False,
            "billable_tokens": 1,
        }

        code, _, write_document = self.run_report(
            dry_run=False,
            records=True,
            run_fields={"structured_output": output},
            first_attempt=first_attempt,
        )

        self.assertEqual(code, 0)
        self.assertIn("It needs a design decision.", write_document.call_args.args[4])
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")

    def test_bug_can_be_picked_again_when_pull_request_fails_to_open(self) -> None:
        code, _, write_document = self.run_report(
            dry_run=False, records=True, open_result="failure"
        )

        self.assertEqual(code, 1)
        write_document.assert_not_called()
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")

    def test_failed_diagnosis_leaves_document_and_returns_bug(self) -> None:
        cases = {
            "no answer": {"structured_output": None},
            "no valid answer": {
                "structured_output": None,
                "failed": True,
                "subtype": "error_max_structured_output_retries",
            },
            "secret": {"structured_output": None, "withheld": True},
        }

        for name, run_fields in cases.items():
            with self.subTest(name):
                code, _, write_document = self.run_report(
                    dry_run=False, records=True, stage_result="failure", run_fields=run_fields
                )

                self.assertEqual(code, 1)
                write_document.assert_called_once()
                self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")

    def test_report_does_not_move_bug_when_person_changed_state(self) -> None:
        _, summary, _ = self.run_report(
            dry_run=False,
            records=True,
            stage_result="failure",
            current=(selection.READY_STATE_ID, None),
        )

        self.move_issue.assert_not_called()
        self.assertIn("changed by a person", summary)

    def test_report_does_not_move_bug_when_person_is_assigned(self) -> None:
        _, summary, _ = self.run_report(
            dry_run=False,
            records=True,
            stage_result="failure",
            current=(selection.DISPATCHED_STATE_ID, "user-1"),
        )

        self.move_issue.assert_not_called()
        self.assertIn("changed by a person", summary)

    def test_failed_document_write_releases_bug_and_still_raises(self) -> None:
        _, summary, _ = self.run_report(
            dry_run=False, records=True, write_error=RuntimeError("boom")
        )

        self.assertIsNotNone(self.raised)
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")
        self.assertIn("The document write failed.", summary)

    def test_dry_run_releases_nothing(self) -> None:
        for records, stage_result in ((False, "failure"), (True, "failure")):
            self.run_report(dry_run=True, records=records, stage_result=stage_result)

            self.move_issue.assert_not_called()

    def test_bug_is_linked_and_stays_in_dispatched_when_pull_request_was_opened(self) -> None:
        address = "https://github.com/shuck-dev/volley/pull/9"

        with patch.object(
            report, "post_graphql", return_value={"attachmentLinkGitHubPR": {"success": True}}
        ) as post_graphql:
            code, summary, _ = self.run_report(dry_run=False, records=True, pull_request=address)

        self.assertEqual(code, 0)
        self.assertEqual(post_graphql.call_args.args[2], {"issueId": "uuid-1", "url": address})
        self.move_issue.assert_not_called()
        self.assertIn(f"Linked {address}", summary)

    def test_failed_release_reports_bug_stays_in_dispatched_and_raises(self) -> None:
        _, summary, _ = self.run_report(
            dry_run=False, records=True, drop=("run.json",), move_error=RuntimeError("boom")
        )

        self.assertIsNotNone(self.raised)
        self.assertIn("It stays in Dispatched", summary)


if __name__ == "__main__":
    unittest.main()
