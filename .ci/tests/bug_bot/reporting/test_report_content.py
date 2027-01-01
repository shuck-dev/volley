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

import issue_state
import report
import run_record
import selection


class ReportContentTests(unittest.TestCase):
    def test_usage_reads_as_one_line(self) -> None:
        usage = {"input_tokens": 2, "cache_creation_input_tokens": 14282, "output_tokens": 8}

        self.assertEqual(
            report.usage_line(usage), "2 input, 14282 cache written, 0 cache read, 8 output tokens"
        )

    def test_model_text_is_fenced_capped_and_cannot_close_fence(self) -> None:
        body = report.fenced("![x](http://example.test) ```` " + "a" * 5000)

        self.assertTrue(body.startswith("`````text\n"))
        self.assertTrue(body.endswith("\n`````"))
        self.assertIn("[cut]", body)
        self.assertTrue(len(body) < run_record.TEXT_LIMIT + 40)

    def test_missing_answer_is_not_reported_as_budget_stop(self) -> None:
        body = report.diagnosis_body(
            {"structured_output": None, "subtype": "success", "partial_text": "Notes"}
        )

        self.assertIn("without a structured answer", body)
        self.assertNotIn("budget", body)

    def test_written_document_is_skipped_by_picker(self) -> None:
        run = {
            "structured_output": None,
            "subtype": "success",
            "partial_text": "Notes",
            "withheld": False,
        }
        pick = {"id": "uuid-1", "identifier": "SH-1", "title": "Ball sticks"}

        with patch.object(
            issue_state, "post_graphql", return_value={"documentCreate": {"success": True}}
        ) as post_graphql:
            report.write_document("key", pick, run, "https://example.test/run/1", "")

        sent = post_graphql.call_args.args[2]["input"]
        self.assertEqual(sent["issueId"], "uuid-1")
        self.assertTrue(sent["title"].endswith(selection.BOT_DOCUMENT_SUFFIX))

    def test_document_holds_location_summary_reproduction_stop_reason_and_run_link(self) -> None:
        output = {
            "summary": "Wrong flag.",
            "reproduction": "Throw twice.",
            "location": "scripts/ball.gd:42",
            "headless_reproducible": True,
        }
        run = {
            "structured_output": output,
            "subtype": "success",
            "partial_text": "",
            "withheld": False,
        }

        body = report.document_body({"title": "Ball sticks"}, run, "https://example.test/run/1", "")

        self.assertIn("scripts/ball.gd:42", body)
        self.assertIn("A headless test can reproduce it.", body)
        self.assertIn("Wrong flag.", body)
        self.assertIn("Throw twice.", body)
        self.assertIn("Stop reason: success.", body)
        self.assertIn("[Bug bot run](https://example.test/run/1)", body)


if __name__ == "__main__":
    unittest.main()
