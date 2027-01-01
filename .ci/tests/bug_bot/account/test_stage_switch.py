import contextlib
import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))

import run_record
import run_stage

from bug_bot.support import assistant_text, jsonl, result

REJECTED = {"type": "rate_limit_event", "rate_limit_info": {"status": "rejected"}}
SPENT = jsonl(
    assistant_text("Looking."), REJECTED, {**result(is_error=True), "api_error_status": 429}
)
FINISHED = jsonl(assistant_text("Done."), {**result(), "structured_output": {"summary": "Fine."}})


class StageSwitchTests(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = Path(self.enterContext(tempfile.TemporaryDirectory()))
        (self.folder / "prompt.md").write_text("prompt")
        self.output_file = self.folder / "output"

    def run_main(self, account, stream, timed_out=False):
        values = {
            "ACCOUNT": account,
            "GITHUB_OUTPUT": str(self.output_file),
            "OUT_DIR": str(self.folder),
            "STAGED_DIR": str(self.folder),
            "STAGE": "root-cause",
            "MAX_TURNS": "1",
            "MAX_MINUTES": "1",
            "MAX_BUDGET_USD": "1",
            "PROMPT_FILE": str(self.folder / "prompt.md"),
            "VOLLEY_AI_DIR": str(self.folder),
            "RUNNER_TEMP": str(self.folder),
        }
        finished = (subprocess.CompletedProcess([], 0, stream, ""), timed_out)

        with (
            mock.patch.dict(os.environ, values),
            mock.patch.object(run_stage, "build_command", return_value=[]),
            mock.patch.object(run_stage, "run_claude", return_value=finished),
            contextlib.redirect_stdout(io.StringIO()),
        ):
            return run_stage.main()

    def record(self):
        return json.loads((self.folder / "run.json").read_text())

    def test_spent_main_account_asks_for_fallback_and_leaves_no_run_record(self) -> None:
        code = self.run_main("main", SPENT)

        self.assertEqual(code, 0)
        self.assertEqual(self.output_file.read_text(), "account_spent=true\n")
        self.assertFalse((self.folder / "run.json").exists())

    def test_fallback_run_record_holds_fallback_result_after_switch(self) -> None:
        self.run_main("main", SPENT)

        code = self.run_main("fallback", FINISHED)

        self.assertEqual(code, 0)
        self.assertEqual(self.record()["structured_output"], {"summary": "Fine."})
        self.assertTrue(run_record.bot_tried(self.record()))

    def test_spent_fallback_account_fails_and_bug_counts_as_untried(self) -> None:
        code = self.run_main("fallback", SPENT)

        self.assertEqual(code, 1)
        self.assertFalse(self.output_file.exists())
        self.assertFalse(run_record.bot_tried(self.record()))
        self.assertTrue((self.folder / "limit-spent").exists())

    def test_spent_main_account_leaves_no_spent_marker(self) -> None:
        self.run_main("main", SPENT)

        self.assertFalse((self.folder / "limit-spent").exists())

    def test_spent_run_cut_off_by_time_cap_counts_as_untried(self) -> None:
        self.run_main("fallback", jsonl(assistant_text("Looking."), REJECTED), timed_out=True)

        self.assertFalse(run_record.bot_tried(self.record()))

    def test_spent_run_holding_secret_fails_without_switching(self) -> None:
        leak = jsonl(assistant_text("sk-ant-oat01-invented"), REJECTED, result(is_error=True))

        code = self.run_main("main", leak)

        self.assertEqual(code, 1)
        self.assertFalse(self.output_file.exists())


if __name__ == "__main__":
    unittest.main()
