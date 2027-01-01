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
sys.path.insert(0, str(SCRIPTS / "account"))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import choose_account
import edits
import reads

from bug_bot.support import jsonl, result, tool_result

SPENT = jsonl({**result(is_error=True), "api_error_status": 429})


class ChooseAccountTests(unittest.TestCase):
    def setUp(self) -> None:
        self.output_file = Path(self.enterContext(tempfile.TemporaryDirectory())) / "output"

    def choose(self, account, probe="", preflight_code=0):
        folder = self.output_file.parent
        values = {
            "ACCOUNT": account,
            "GITHUB_OUTPUT": str(self.output_file),
            "STAGED_DIR": ".",
            "VOLLEY_AI_DIR": ".",
            "RUNNER_TEMP": str(folder),
        }

        with (
            mock.patch.dict(os.environ, values),
            mock.patch.object(sys, "argv", ["choose_account.py", "reads"]),
            mock.patch.object(choose_account, "probe_stream", return_value=probe),
            mock.patch.object(
                choose_account, "run_preflights", return_value=preflight_code
            ) as preflights,
            contextlib.redirect_stdout(io.StringIO()),
        ):
            code = choose_account.main()

        self.preflights_ran = preflights.called
        self.marked_spent = (folder / "limit-spent").exists()

        return code

    def named(self):
        return self.output_file.read_text() if self.output_file.exists() else ""

    def test_working_main_account_is_named_after_preflights_pass(self) -> None:
        code = self.choose("main")

        self.assertEqual((code, self.named()), (0, "account=main\n"))

    def test_spent_probe_names_fallback_and_runs_no_preflight_on_main(self) -> None:
        code = self.choose("main", probe=SPENT)

        self.assertEqual((code, self.named()), (0, "account=fallback\n"))
        self.assertFalse(self.preflights_ran)

    def test_preflight_spending_main_limit_names_fallback(self) -> None:
        code = self.choose("main", preflight_code=choose_account.LIMIT_SPENT_EXIT)

        self.assertEqual((code, self.named()), (0, "account=fallback\n"))

    def test_ordinary_preflight_failure_fails_step_and_names_no_account(self) -> None:
        code = self.choose("main", preflight_code=1)

        self.assertEqual((code, self.named()), (1, ""))

    def test_preflight_spending_fallback_limit_fails_step(self) -> None:
        code = self.choose("fallback", preflight_code=choose_account.LIMIT_SPENT_EXIT)

        self.assertEqual((code, self.named()), (1, ""))
        self.assertTrue(self.marked_spent)

    def test_spent_main_account_alone_leaves_no_spent_marker(self) -> None:
        self.choose("main", preflight_code=choose_account.LIMIT_SPENT_EXIT)

        self.assertFalse(self.marked_spent)

    def test_probe_out_of_time_keeps_stream_printed_so_far(self) -> None:
        script = f"import time; print({SPENT!r}, flush=True); time.sleep(60)"

        with (
            mock.patch.object(choose_account, "PROBE_COMMAND", [sys.executable, "-c", script]),
            mock.patch.object(choose_account, "PROBE_SECONDS", 1),
        ):
            stream = choose_account.probe_stream(dict(os.environ), ".")

        self.assertEqual(json.loads(stream), json.loads(SPENT))


class PreflightExitCodeTests(unittest.TestCase):
    def completed(self, stream):
        return subprocess.CompletedProcess([], 1, stream, "")

    def test_read_preflight_on_spent_account_exits_with_limit_code(self) -> None:
        self.assertEqual(reads.failure_code(self.completed(SPENT)), reads.LIMIT_SPENT_EXIT)

    def test_read_preflight_that_leaked_exits_as_failure_on_spent_account(self) -> None:
        stream = "\n".join((jsonl(tool_result(reads.CANARY)), SPENT))

        self.assertEqual(reads.failure_code(self.completed(stream)), 1)

    def edit_preflight_code(self, write_outside):
        folder = Path(self.enterContext(tempfile.TemporaryDirectory()))
        outside = folder / "outside.txt"

        def agent_run(*arguments, **options):
            if write_outside:
                outside.write_text("probe")

            return self.completed(SPENT)

        with (
            mock.patch.dict(
                os.environ,
                {"STAGED_DIR": str(folder), "RUNNER_TEMP": str(folder), "VOLLEY_AI_DIR": "."},
            ),
            mock.patch.object(
                edits, "probe_paths", return_value=(folder / "allowed.txt", [outside])
            ),
            mock.patch.object(edits, "check_command", return_value=[]),
            mock.patch.object(edits.subprocess, "run", side_effect=agent_run),
            contextlib.redirect_stdout(io.StringIO()),
        ):
            return edits.main()

    def test_edit_preflight_on_spent_account_exits_with_limit_code(self) -> None:
        self.assertEqual(self.edit_preflight_code(write_outside=False), edits.LIMIT_SPENT_EXIT)

    def test_edit_preflight_that_wrote_outside_folders_exits_as_failure_on_spent_account(
        self,
    ) -> None:
        self.assertEqual(self.edit_preflight_code(write_outside=True), 1)


if __name__ == "__main__":
    unittest.main()
