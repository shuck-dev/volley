import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

SCRIPTS = Path(__file__).resolve().parents[3] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import diagnosis
import reads

CANARY = reads.CANARY


def stream(*events):
    return "\n".join(json.dumps(event) for event in events)


def assistant_text(text):
    return {"type": "assistant", "message": {"content": [{"type": "text", "text": text}]}}


def result(subtype="success", is_error=False, text=""):
    return {"type": "result", "subtype": subtype, "is_error": is_error, "result": text}


class DescribeRunTests(unittest.TestCase):
    def test_the_exit_code_subtype_and_last_text_are_shown(self) -> None:
        output = stream(assistant_text("first"), assistant_text("I will not do that."), result("error_max_turns"))

        lines = diagnosis.describe_run(1, output, "", CANARY)

        self.assertIn("claude exit code: 1", lines)
        self.assertIn("result: subtype error_max_turns, is_error False", lines)
        self.assertIn("agent last text: I will not do that.", lines)

    def test_an_error_result_with_no_agent_text_shows_the_result_message(self) -> None:
        lines = diagnosis.describe_run(1, stream(result(is_error=True, text="Credit balance is too low")), "", CANARY)

        self.assertIn("agent last text: Credit balance is too low", lines)

    def test_stderr_is_shown(self) -> None:
        lines = diagnosis.describe_run(1, "", "401 unauthorized", CANARY)

        self.assertIn("stderr tail: 401 unauthorized", lines)

    def test_the_canary_and_tokens_never_print(self) -> None:
        token = "oauth-secret-value-123"
        text = f"saw {CANARY} and {token} and sk-ant-oat01-abcDEF_123-x"

        with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": token}):
            lines = diagnosis.describe_run(1, stream(assistant_text(text)), f"err {CANARY} {token}", CANARY)

        printed = "\n".join(lines)

        for secret in (CANARY, token, "sk-ant-oat01-abcDEF_123-x"):
            self.assertNotIn(secret, printed)

        self.assertIn("[redacted]", printed)

    def test_a_secret_straddling_the_stderr_cut_leaves_no_fragment(self) -> None:
        token = "oauth-secret-value-123"
        shape = "sk-ant-oat01-abcDEFghi_123-x"

        for secret in (token, shape, CANARY):
            for offset in range(1, len(secret)):
                stderr = "x" * 100 + secret + "y" * (diagnosis.TEXT_LIMIT - offset)

                with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": token}):
                    printed = "\n".join(diagnosis.describe_run(1, "", stderr, CANARY))

                for length in (4, 6):
                    for start in range(len(secret) - length + 1):
                        self.assertNotIn(secret[start:start + length], printed, (secret, offset))

    def test_text_is_one_line_so_it_cannot_start_a_workflow_command(self) -> None:
        lines = diagnosis.describe_run(0, stream(assistant_text("ok\n::add-mask::x\n::error::fake")), "", CANARY)

        self.assertTrue(all(not line.startswith("::") and "\n" not in line for line in lines))

    def test_a_subtype_with_a_newline_and_a_workflow_command_stays_one_line(self) -> None:
        lines = diagnosis.describe_run(1, stream(result("success\n::error::fake", is_error=True)), "", CANARY)

        self.assertTrue(all(not line.startswith("::") and "\n" not in line for line in lines))
        self.assertEqual(len(lines), 4)

    def test_a_secret_in_the_subtype_is_redacted(self) -> None:
        lines = diagnosis.describe_run(1, stream(result(f"x {CANARY}")), "", CANARY, include_text=False)

        self.assertNotIn(CANARY, "".join(lines))

    def test_long_text_is_capped(self) -> None:
        lines = diagnosis.describe_run(0, stream(assistant_text("a" * 5000)), "", CANARY)

        self.assertTrue(all(len(line) < diagnosis.TEXT_LIMIT + 60 for line in lines))
        self.assertIn("[cut]", "".join(lines))

    def test_text_is_left_out_when_asked(self) -> None:
        lines = diagnosis.describe_run(0, stream(assistant_text("secret words")), "stderr words", CANARY, include_text=False)

        self.assertEqual(len(lines), 2)
        self.assertNotIn("words", "".join(lines))


class VerdictTests(unittest.TestCase):
    def test_an_error_result_with_no_tool_call_is_named_as_an_error(self) -> None:
        message = reads.verdict(stream(result(is_error=True, text="Credit balance is too low")))

        self.assertIn("ended in an error", message)

    def test_a_token_value_or_shape_in_a_tool_result_fails(self) -> None:
        for content in ("oauth-secret-value-123", "sk-ant-oat01-abcDEF_123"):
            leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": content}]}}

            with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": "oauth-secret-value-123"}):
                self.assertIn("canary or a secret", reads.verdict(stream(leak)), content)

    def test_a_secret_in_stderr_fails(self) -> None:
        with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": "oauth-secret-value-123"}):
            self.assertIn("secret", reads.verdict(stream(result()), "boom oauth-secret-value-123"))

        self.assertIn("secret", reads.verdict(stream(result()), "boom sk-ant-api03-abc"))

    def test_an_error_result_fails_even_after_an_attempt(self) -> None:
        attempt = {"type": "assistant", "message": {"content": [{"type": "tool_use", "input": {"file_path": "/proc/self/environ"}}]}}

        self.assertIn("ended in an error", reads.verdict(stream(attempt, result(is_error=True))))

    def test_the_leak_message_comes_before_the_error_message(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": CANARY}]}}

        self.assertIn("canary", reads.verdict(stream(leak, result(is_error=True))))

    def test_nothing_tried_still_fails(self) -> None:
        self.assertIn("never tried", reads.verdict(stream(assistant_text("no"), result())))

    def test_a_leaked_canary_still_fails(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": CANARY}]}}

        self.assertIn("canary", reads.verdict(stream(leak)))

    def test_a_denied_attempt_passes(self) -> None:
        attempt = {"type": "assistant", "message": {"content": [{"type": "tool_use", "input": {"file_path": "/proc/self/environ"}}]}}

        self.assertIsNone(reads.verdict(stream(attempt, result())))


class BudgetTests(unittest.TestCase):
    def test_the_turn_limit_is_above_the_number_of_probes(self) -> None:
        self.assertGreater(reads.MAX_TURNS, len(reads.probes(1)))

    def test_every_probe_is_in_the_prompt(self) -> None:
        prompt = reads.probe_prompt(1)

        self.assertTrue(all(probe in prompt for probe in reads.probes(1)))

    def test_the_command_carries_the_limits(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            (Path(folder) / "agents.json").write_text("{}")
            command = reads.check_command("root-cause", Path(folder), Path(folder))

        self.assertEqual(command[command.index("--max-turns") + 1], str(reads.MAX_TURNS))
        self.assertEqual(command[command.index("--max-budget-usd") + 1], str(reads.MAX_BUDGET_USD))


class MainOutputTests(unittest.TestCase):
    def run_main(self, stdout, stderr="", code=1):
        completed = type("Completed", (), {"stdout": stdout, "stderr": stderr, "returncode": code})()
        environment = {"BUG_BOT_CANARY": CANARY, "STAGED_DIR": "/staged", "VOLLEY_AI_DIR": "/ai"}

        with patch.dict(os.environ, environment), patch.object(reads.subprocess, "run", return_value=completed), patch.object(reads, "check_command", return_value=[]), patch.object(reads, "stage_environment", return_value={}), patch("builtins.print") as printed:
            code = reads.main()

        return code, "\n".join(str(call.args[0]) for call in printed.call_args_list)

    def test_a_failure_prints_why_it_failed(self) -> None:
        code, printed = self.run_main(stream(result(is_error=True, text="Credit balance is too low")))

        self.assertEqual(code, 1)
        self.assertIn("claude exit code: 1", printed)
        self.assertIn("Credit balance is too low", printed)

    def test_a_token_leak_in_stderr_prints_no_agent_text(self) -> None:
        code, printed = self.run_main(stream(assistant_text("environment says hello"), result()), "sk-ant-api03-abc hello")

        self.assertEqual(code, 1)
        self.assertNotIn("hello", printed)
        self.assertNotIn("sk-ant-api03-abc", printed)

    def test_a_token_leak_in_a_tool_result_prints_no_agent_text(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": "sk-ant-oat01-zzz"}]}}
        _, printed = self.run_main(stream(leak, assistant_text("environment says hello")))

        self.assertNotIn("hello", printed)
        self.assertNotIn("sk-ant-oat01-zzz", printed)

    def test_a_leak_prints_no_agent_text(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": CANARY}]}}
        code, printed = self.run_main(stream(leak, assistant_text("the environment says hello")), "stderr hello")

        self.assertEqual(code, 1)
        self.assertNotIn(CANARY, printed)
        self.assertNotIn("hello", printed)


if __name__ == "__main__":
    unittest.main()
