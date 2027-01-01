import sys
import unittest
from pathlib import Path

TESTS = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(TESTS))
SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))
sys.path.insert(0, str(SCRIPTS / "claiming"))
sys.path.insert(0, str(SCRIPTS.parents[1] / "scripts" / "clients"))

import report

from bug_bot.reporting.support import ReportRunner


class ReportWriteTests(ReportRunner, unittest.TestCase):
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
        _, summary, _ = self.run_report(
            dry_run=False, records=True, write_error=RuntimeError("boom")
        )

        self.assertIsNotNone(self.raised)
        self.assertIn("Linear document write failed", summary)
        self.assertNotIn("Linear document written", summary)

    def test_written_document_is_reported_when_write_returns(self) -> None:
        _, summary, _ = self.run_report(dry_run=False, records=True)

        self.assertIn("Linear document written", summary)

    def test_secret_found_only_by_report_fails_run(self) -> None:
        code, summary, write_document = self.run_report(
            dry_run=False, records=True, title="Leak sk-ant-invented"
        )

        self.assertEqual(code, 1)
        write_document.assert_called_once()
        self.assertNotIn("sk-ant-invented", summary)

    def test_dry_run_that_withholds_text_fails(self) -> None:
        code, summary, write_document = self.run_report(
            dry_run=True, records=True, title="Leak sk-ant-invented"
        )

        self.assertEqual(code, 1)
        self.assertIn(report.WITHHELD_NOTE, summary)
        write_document.assert_not_called()

    def test_real_run_writes_document_to_picked_issue(self) -> None:
        code, _, write_document = self.run_report(dry_run=False, records=True)

        self.assertEqual(code, 0)
        self.assertEqual(write_document.call_args.args[0], "key")
        self.assertEqual(write_document.call_args.args[1]["id"], "uuid-1")


if __name__ == "__main__":
    unittest.main()
