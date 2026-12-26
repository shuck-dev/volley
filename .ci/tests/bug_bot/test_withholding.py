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
PICK = {"id": "uuid-1", "identifier": "SH-1", "title": "Ball sticks", "prior_state_id": "state-ready"}
OUTPUT = {"summary": "Wrong flag.", "reproduction": "Throw twice.", "location": "scripts/ball.gd:42", "headless_reproducible": True}


def make_run(**overrides):
    return {
        "structured_output": OUTPUT, "partial_text": "", "subtype": "success", "failed": False, "withheld": False,
        "billable_tokens": 1, "first_turn_usage": {}, **overrides,
    }


class PublishedTextTests(unittest.TestCase):
    def published(self, pick, run):
        return "".join((
            report.summary_text(pick, run, False),
            report.document_title(pick, run),
            report.document_body(pick, run, "https://example.test/run/1"),
        ))

    def test_clean_text_is_published(self) -> None:
        published = self.published(PICK, make_run())

        self.assertIn("scripts/ball.gd:42", published)
        self.assertIn("Ball sticks", published)
        self.assertNotIn("withheld", published)

    def test_a_secret_in_any_model_or_issue_text_publishes_none_of_it(self) -> None:
        cases = {
            "summary": (PICK, make_run(structured_output={**OUTPUT, "summary": f"Saw {TOKEN}"})),
            "location": (PICK, make_run(structured_output={**OUTPUT, "location": secret_check.CANARY})),
            "notes": (PICK, make_run(structured_output=None, partial_text=f"token {TOKEN}")),
            "title": ({**PICK, "title": f"Leak {TOKEN}"}, make_run()),
            "stage": (PICK, make_run(withheld=True)),
        }

        for name, (pick, run) in cases.items():
            with self.subTest(name):
                published = self.published(pick, run)

                self.assertIn(report.WITHHELD_NOTE, published)

                for text in (TOKEN, secret_check.CANARY, "scripts/ball.gd", "Wrong flag.", "Throw twice.", "Ball sticks"):
                    self.assertNotIn(text, published)

    def test_the_linear_key_is_caught_by_its_value(self) -> None:
        with patch.dict(os.environ, {"LINEAR_API_KEY": "invented-linear-value"}):
            published = self.published(PICK, make_run(partial_text="invented-linear-value", structured_output=None))

        self.assertNotIn("invented-linear-value", published)


class DocumentTitleTests(unittest.TestCase):
    def test_every_document_title_ends_with_the_suffix_the_picker_skips(self) -> None:
        runs = {"root cause": make_run(), "no diagnosis": make_run(structured_output=None), "withheld": make_run(withheld=True)}

        for name, run in runs.items():
            with self.subTest(name):
                title = report.document_title(PICK, run)

                self.assertTrue(title.endswith(selection.BOT_DOCUMENT_SUFFIX))
                self.assertIn("root cause" if name == "root cause" else "no diagnosis", title)


class StageRecordTests(unittest.TestCase):
    def run_stage_main(self, text, environment=None, stderr=""):
        """Run run_stage.main over a stubbed claude run whose notes are text, returning its exit code and run record."""

        stream = jsonl(
            {"type": "assistant", "message": {"content": [{"type": "text", "text": text}]}},
            {"type": "result", "subtype": "success", "is_error": False, "structured_output": {"summary": "Fine."}},
        )
        completed = run_stage.subprocess.CompletedProcess([], 0, stdout=stream, stderr=stderr)

        with tempfile.TemporaryDirectory() as folder:
            prompt = Path(folder) / "prompt.md"
            prompt.write_text("prompt")
            values = {
                "OUT_DIR": folder, "STAGED_DIR": folder, "STAGE": "root-cause", "MAX_TURNS": "1",
                "MAX_BUDGET_USD": "1", "PROMPT_FILE": str(prompt), "VOLLEY_AI_DIR": folder, **(environment or {}),
            }

            with patch.dict(os.environ, values), patch.object(run_stage, "build_command", return_value=[]), patch.object(run_stage.subprocess, "run", return_value=completed), patch.object(run_stage.sys, "stderr", new_callable=io.StringIO) as log:
                code = run_stage.main()

            self.log = log.getvalue()

            return code, json.loads((Path(folder) / "run.json").read_text())

    def test_a_clean_run_keeps_its_text(self) -> None:
        code, run = self.run_stage_main("Likely in ball.gd")

        self.assertEqual(code, 0)
        self.assertFalse(run["withheld"])
        self.assertEqual(run["partial_text"], "Likely in ball.gd")

    def test_stderr_reaches_the_log_redacted(self) -> None:
        stderr = f"401 for invented-claude-value\nalso {TOKEN} and {secret_check.CANARY}\n"

        self.run_stage_main("Notes", {"CLAUDE_CODE_OAUTH_TOKEN": "invented-claude-value"}, stderr)

        self.assertIn("claude stderr: 401 for [redacted]", self.log)

        for secret in ("invented-claude-value", TOKEN, secret_check.CANARY):
            self.assertNotIn(secret, self.log)

    def test_no_stderr_line_reads_as_a_workflow_command(self) -> None:
        self.run_stage_main("Notes", stderr="::add-mask::x\n  ::error::fake\rok\r::stop-commands::y")

        lines = self.log.splitlines()

        self.assertEqual(len(lines), 4)
        self.assertTrue(all(line.startswith("claude stderr: ") for line in lines))

    def test_empty_stderr_logs_nothing(self) -> None:
        self.run_stage_main("Notes")

        self.assertEqual(self.log, "")

    def test_the_run_record_drops_text_holding_the_claude_token(self) -> None:
        code, run = self.run_stage_main("saw invented-claude-value", {"CLAUDE_CODE_OAUTH_TOKEN": "invented-claude-value"})

        self.assertEqual(code, 1)
        self.assertTrue(run["withheld"])
        self.assertNotIn("invented-claude-value", json.dumps(run))
        self.assertIsNone(run["structured_output"])


if __name__ == "__main__":
    unittest.main()
