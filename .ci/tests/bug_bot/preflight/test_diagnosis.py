import json
import os
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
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




if __name__ == "__main__":
    unittest.main()
