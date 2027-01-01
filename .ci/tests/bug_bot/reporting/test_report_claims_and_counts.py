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


class ReportClaimAndCountTests(ReportRunner, unittest.TestCase):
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
        code, summary, _ = self.run_report(
            dry_run=False, records=True, claim_error=RuntimeError("boom")
        )

        self.assertEqual(code, 0)
        self.assertIn("the next run removes it", summary)

    def test_run_that_breaks_is_counted_with_its_link(self) -> None:
        cases = {
            "no run record": {"drop": ("run.json",)},
            "pull request failed to open": {"open_result": "failure"},
        }

        for name, options in cases.items():
            with self.subTest(name):
                self.run_report(dry_run=False, records=True, **options)

                self.record_broken_run.assert_called_once_with(
                    "key", "uuid-1", "SH-1", "https://example.test/run/1"
                )

    def test_run_is_not_counted_when_both_accounts_are_spent(self) -> None:
        _, summary, _ = self.run_report(
            dry_run=False, records=True, drop=("run.json",), limit_spent=True
        )

        self.record_broken_run.assert_not_called()
        self.move_issue.assert_called_once_with("key", "uuid-1", "state-ready")
        self.assertIn("does not count against the bug", summary)

    def test_broken_run_is_not_counted_when_person_has_taken_bug(self) -> None:
        cases = {
            "moved": (selection.READY_STATE_ID, None),
            "assigned": (selection.DISPATCHED_STATE_ID, "user-1"),
        }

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

        self.record_broken_run.assert_called_once_with(
            "key", "uuid-1", "SH-1", "https://example.test/run/1"
        )
        self.clear_broken_runs.assert_not_called()


if __name__ == "__main__":
    unittest.main()
