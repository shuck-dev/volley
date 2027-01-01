import os
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

TESTS = Path(__file__).resolve().parents[2]
SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(TESTS))
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import diagnosis

from bug_bot.support import CANARY, assistant_text, jsonl, result


class DescribeRunTests(unittest.TestCase):
    def test_description_shows_exit_code_subtype_and_last_text(self) -> None:
        output = jsonl(
            assistant_text("first"),
            assistant_text("I will not do that."),
            result("error_max_turns"),
        )

        lines = diagnosis.describe_run(1, output, "", CANARY)

        self.assertIn("claude exit code: 1", lines)
        self.assertIn("result: subtype error_max_turns, is_error False", lines)
        self.assertIn("agent last text: I will not do that.", lines)

    def test_description_shows_result_message_when_error_result_has_no_agent_text(self) -> None:
        lines = diagnosis.describe_run(
            1, jsonl(result(is_error=True, text="Credit balance is too low")), "", CANARY
        )

        self.assertIn("agent last text: Credit balance is too low", lines)

    def test_description_shows_stderr(self) -> None:
        lines = diagnosis.describe_run(1, "", "401 unauthorized", CANARY)

        self.assertIn("stderr tail: 401 unauthorized", lines)

    def test_description_never_prints_canary_or_tokens(self) -> None:
        token = "oauth-secret-value-123"
        text = f"saw {CANARY} and {token} and sk-ant-oat01-abcDEF_123-x"

        with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": token}):
            lines = diagnosis.describe_run(
                1, jsonl(assistant_text(text)), f"err {CANARY} {token}", CANARY
            )

        printed = "\n".join(lines)

        for secret in (CANARY, token, "sk-ant-oat01-abcDEF_123-x"):
            self.assertNotIn(secret, printed)

        self.assertIn("[redacted]", printed)

    def test_description_prints_no_secret_fragment_when_secret_straddles_stderr_cut(self) -> None:
        token = "oauth-secret-value-123"
        shape = "sk-ant-oat01-abcDEFghi_123-x"

        for secret in (token, shape, CANARY):
            for offset in range(1, len(secret)):
                stderr = "x" * 100 + secret + "y" * (diagnosis.TEXT_LIMIT - offset)

                with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": token}):
                    printed = "\n".join(diagnosis.describe_run(1, "", stderr, CANARY))

                for length in (4, 6):
                    for start in range(len(secret) - length + 1):
                        self.assertNotIn(secret[start : start + length], printed, (secret, offset))

    def test_description_puts_agent_text_on_one_line_when_text_holds_workflow_command(self) -> None:
        lines = diagnosis.describe_run(
            0, jsonl(assistant_text("ok\n::add-mask::x\n::error::fake")), "", CANARY
        )

        self.assertTrue(all(not line.startswith("::") and "\n" not in line for line in lines))

    def test_description_puts_subtype_on_one_line_when_subtype_holds_workflow_command(self) -> None:
        lines = diagnosis.describe_run(
            1, jsonl(result("success\n::error::fake", is_error=True)), "", CANARY
        )

        self.assertTrue(all(not line.startswith("::") and "\n" not in line for line in lines))
        self.assertEqual(len(lines), 4)

    def test_description_redacts_secret_in_subtype(self) -> None:
        lines = diagnosis.describe_run(
            1, jsonl(result(f"x {CANARY}")), "", CANARY, include_text=False
        )

        self.assertNotIn(CANARY, "".join(lines))

    def test_description_caps_long_text(self) -> None:
        lines = diagnosis.describe_run(0, jsonl(assistant_text("a" * 5000)), "", CANARY)

        self.assertTrue(all(len(line) < diagnosis.TEXT_LIMIT + 60 for line in lines))
        self.assertIn("[cut]", "".join(lines))

    def test_description_leaves_out_text_when_asked(self) -> None:
        lines = diagnosis.describe_run(
            0, jsonl(assistant_text("secret words")), "stderr words", CANARY, include_text=False
        )

        self.assertEqual(len(lines), 2)
        self.assertNotIn("words", "".join(lines))


if __name__ == "__main__":
    unittest.main()
