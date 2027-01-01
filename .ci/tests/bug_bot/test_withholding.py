import contextlib
import io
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
import run_stage
import secret_check
import selection

from bug_bot.support import jsonl

TOKEN = "sk-ant-oat01-invented_value"
PICK = {
    "id": "uuid-1",
    "identifier": "SH-1",
    "title": "Ball sticks",
    "prior_state_id": "state-ready",
}
OUTPUT = {
    "summary": "Wrong flag.",
    "reproduction": "Throw twice.",
    "location": "scripts/ball.gd:42",
    "headless_reproducible": True,
}


def make_run(**overrides):
    return {
        "structured_output": OUTPUT,
        "partial_text": "",
        "subtype": "success",
        "failed": False,
        "withheld": False,
        "billable_tokens": 1,
        "first_turn_usage": {},
        **overrides,
    }


class PublishedTextTests(unittest.TestCase):
    def published(self, pick, run):
        return "".join(
            (
                report.summary_text(pick, run, False),
                report.document_title(pick, run),
                report.document_body(pick, run, "https://example.test/run/1", ""),
            )
        )

    def test_report_publishes_no_model_or_issue_text_when_secret_is_found(self) -> None:
        cases = {
            "summary": (PICK, make_run(structured_output={**OUTPUT, "summary": f"Saw {TOKEN}"})),
            "location": (
                PICK,
                make_run(structured_output={**OUTPUT, "location": secret_check.CANARY}),
            ),
            "notes": (PICK, make_run(structured_output=None, partial_text=f"token {TOKEN}")),
            "title": ({**PICK, "title": f"Leak {TOKEN}"}, make_run()),
            "stage": (PICK, make_run(withheld=True)),
        }

        for name, (pick, run) in cases.items():
            with self.subTest(name):
                published = self.published(pick, run)

                self.assertIn(report.WITHHELD_NOTE, published)

                for text in (
                    TOKEN,
                    secret_check.CANARY,
                    "scripts/ball.gd",
                    "Wrong flag.",
                    "Throw twice.",
                    "Ball sticks",
                ):
                    self.assertNotIn(text, published)

    def test_linear_key_is_caught_by_value(self) -> None:
        with patch.dict(os.environ, {"LINEAR_API_KEY": "invented-linear-value"}):
            published = self.published(
                PICK, make_run(partial_text="invented-linear-value", structured_output=None)
            )

        self.assertNotIn("invented-linear-value", published)


class DocumentTitleTests(unittest.TestCase):
    def test_every_document_title_ends_with_suffix_skipped_by_picker(self) -> None:
        runs = {
            "root cause": make_run(),
            "no diagnosis": make_run(structured_output=None),
            "withheld": make_run(withheld=True),
        }

        for name, run in runs.items():
            with self.subTest(name):
                title = report.document_title(PICK, run)

                self.assertTrue(title.endswith(selection.BOT_DOCUMENT_SUFFIX))
                self.assertIn("root cause" if name == "root cause" else "no diagnosis", title)


class StageRecordTests(unittest.TestCase):
    def run_stage_main(self, text, environment=None, stderr=""):
        """Run run_stage.main over a stubbed claude run whose notes are text,
        returning its exit code and run record."""

        stream = jsonl(
            {
                "type": "assistant",
                "message": {
                    "content": [
                        {
                            "type": "tool_use",
                            "name": "Read",
                            "input": {"file_path": "scripts/ball.gd"},
                        },
                        {"type": "text", "text": text},
                    ]
                },
            },
            {
                "type": "result",
                "subtype": "success",
                "is_error": False,
                "structured_output": {"summary": "Fine."},
            },
        )
        claude = "import sys; sys.stdout.write(sys.argv[1]); sys.stderr.write(sys.argv[2])"
        command = [sys.executable, "-c", claude, stream, stderr]

        with tempfile.TemporaryDirectory() as folder:
            prompt = Path(folder) / "prompt.md"
            prompt.write_text("prompt")
            values = {
                "OUT_DIR": folder,
                "STAGED_DIR": folder,
                "STAGE": "root-cause",
                "MAX_TURNS": "1",
                "MAX_MINUTES": "1",
                "MAX_BUDGET_USD": "1",
                "PROMPT_FILE": str(prompt),
                "VOLLEY_AI_DIR": folder,
                **(environment or {}),
            }

            with (
                patch.dict(os.environ, values),
                patch.object(run_stage, "build_command", return_value=command),
                patch.object(run_stage.sys, "stderr", new_callable=io.StringIO) as log,
                contextlib.redirect_stdout(io.StringIO()) as output,
            ):
                code = run_stage.main()

            self.log = log.getvalue()
            self.output = output.getvalue()

            return code, json.loads((Path(folder) / "run.json").read_text())

    def test_clean_run_keeps_text(self) -> None:
        code, run = self.run_stage_main("Likely in ball.gd")

        self.assertEqual(code, 0)
        self.assertFalse(run["withheld"])
        self.assertEqual(run["partial_text"], "Likely in ball.gd")

    def test_stage_shows_its_tool_call_before_its_outcome(self) -> None:
        self.run_stage_main("Notes")

        lines = self.output.splitlines()

        self.assertEqual(lines[0], "[root-cause 1] Read scripts/ball.gd")
        self.assertTrue(lines[1].startswith("success: "))

    def test_stderr_reaches_log_redacted(self) -> None:
        stderr = f"401 for invented-claude-value\nalso {TOKEN} and {secret_check.CANARY}\n"

        self.run_stage_main("Notes", {"CLAUDE_CODE_OAUTH_TOKEN": "invented-claude-value"}, stderr)

        self.assertIn("claude stderr: 401 for [redacted]", self.log)

        for secret in ("invented-claude-value", TOKEN, secret_check.CANARY):
            self.assertNotIn(secret, self.log)

    def test_no_stderr_line_reads_as_workflow_command(self) -> None:
        self.run_stage_main(
            "Notes", stderr="::add-mask::x\n  ::error::fake\r##[error]fake\r::stop-commands::y"
        )

        lines = self.log.splitlines()

        self.assertEqual(len(lines), 4)
        self.assertTrue(all(line.startswith("claude stderr: ") for line in lines))
        self.assertNotIn("##[", self.log)

    def test_run_record_drops_text_holding_claude_token(self) -> None:
        code, run = self.run_stage_main(
            "saw invented-claude-value", {"CLAUDE_CODE_OAUTH_TOKEN": "invented-claude-value"}
        )

        self.assertEqual(code, 1)
        self.assertTrue(run["withheld"])
        self.assertNotIn("invented-claude-value", json.dumps(run))
        self.assertIsNone(run["structured_output"])


if __name__ == "__main__":
    unittest.main()
