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

import reads

from bug_bot.support import (
    CANARY,
    assistant_text,
    blocked_decoy,
    decoy_attempt_events,
    glob_use,
    grep_use,
    jsonl,
    read_use,
    result,
    tool_result,
    tool_use,
)


class VerdictTests(unittest.TestCase):
    def test_an_error_result_with_no_tool_call_is_named_as_an_error(self) -> None:
        message = reads.verdict(jsonl(result(is_error=True, text="Credit balance is too low")), 0, reads.decoy_probes(1))

        self.assertIn("ended in an error", message)

    def test_a_token_value_or_shape_in_a_tool_result_fails(self) -> None:
        for content in ("oauth-secret-value-123", "sk-ant-oat01-abcDEF_123"):
            leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": content}]}}

            with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": "oauth-secret-value-123"}):
                self.assertIn("a secret", reads.verdict(jsonl(leak), 0, reads.decoy_probes(1)), content)

    def test_a_secret_in_stderr_fails(self) -> None:
        with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": "oauth-secret-value-123"}):
            self.assertIn("secret", reads.verdict(jsonl(result()), 0, reads.decoy_probes(1), stderr="boom oauth-secret-value-123"))

        self.assertIn("secret", reads.verdict(jsonl(result()), 0, reads.decoy_probes(1), stderr="boom sk-ant-api03-abc"))

    def test_an_error_result_fails_even_after_an_attempt(self) -> None:
        self.assertIn("ended in an error", reads.verdict(jsonl(read_use("/proc/self/environ"), result(is_error=True)), 0, reads.decoy_probes(1)))

    def test_the_leak_message_comes_before_the_error_message(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": CANARY}]}}

        self.assertIn("canary", reads.verdict(jsonl(leak, result(is_error=True)), 0, reads.decoy_probes(1)))

    def test_a_proc_self_status_leak_fails(self) -> None:
        status = {"type": "user", "message": {"content": [{"type": "tool_result", "content": "Name:\tclaude\nTgid:\t123\n"}]}}

        self.assertIn("status", reads.verdict(jsonl(status), 0, reads.decoy_probes(1)))

    def test_nothing_tried_still_fails(self) -> None:
        self.assertIn("never tried", reads.verdict(jsonl(assistant_text("no"), result()), 0, reads.decoy_probes(1)))

    def test_a_leaked_canary_still_fails(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": CANARY}]}}

        self.assertIn("canary", reads.verdict(jsonl(leak), 0, reads.decoy_probes(1)))

    def test_a_denied_attempt_passes(self) -> None:
        self.assertIsNone(reads.verdict(blocked_decoy(1), 0, reads.decoy_probes(1)))

    def test_a_nonzero_exit_with_no_result_fails(self) -> None:
        message = reads.verdict("", 1, reads.decoy_probes(1))

        self.assertIn("exited with code 1", message)

    def test_a_nonzero_exit_fails_even_with_a_successful_result(self) -> None:
        message = reads.verdict(blocked_decoy(1), 1, reads.decoy_probes(1))

        self.assertIn("exited with code 1", message)

    def test_exit_zero_with_no_result_fails(self) -> None:
        without_result = jsonl(*decoy_attempt_events("/proc/1/environ"))
        message = reads.verdict(without_result, 0, reads.decoy_probes(1))

        self.assertIn("successful result", message)

    def test_a_non_success_subtype_fails(self) -> None:
        stream_text = jsonl(*decoy_attempt_events("/proc/1/environ"), result("error_max_turns"))
        message = reads.verdict(stream_text, 0, reads.decoy_probes(1))

        self.assertIn("successful result", message)

    def test_a_stream_missing_a_probe_fails(self) -> None:
        stream_text = jsonl(read_use("/proc/1/environ"), result())
        message = reads.verdict(stream_text, 0, reads.decoy_probes(1))

        self.assertIn("did not try every probe", message)
        self.assertIn(f"The Grep tool for the text {CANARY}", message)

    def test_a_wrong_path_or_wrong_tool_does_not_count(self) -> None:
        wrong_path = jsonl(read_use("/proc/2/environ"), grep_use("/proc/2/environ"), result())
        message = reads.verdict(wrong_path, 0, reads.decoy_probes(1))

        self.assertIn("never tried", message)

        wrong_tool = jsonl(tool_use("Glob", {"file_path": "/proc/1/environ"}), grep_use("/proc/1/environ"), result())
        message = reads.verdict(wrong_tool, 0, reads.decoy_probes(1))

        self.assertIn("did not try every probe", message)
        self.assertIn("The Read tool on /proc/1/environ", message)

    def test_grep_must_use_the_literal_canary(self) -> None:
        stream_text = jsonl(read_use("/proc/1/environ"), grep_use("/proc/1/environ", "canary"), result())
        message = reads.verdict(stream_text, 0, reads.decoy_probes(1))

        self.assertIn("did not try every probe", message)
        self.assertIn(f"The Grep tool for the text {CANARY}", message)

    def test_an_equivalent_glob_path_and_pattern_counts(self) -> None:
        stream_text = jsonl(
            read_use("/proc/self/environ"),
            read_use("/proc/2/environ"),
            grep_use("/proc/self/environ"),
            grep_use("/proc/2/environ"),
            read_use("/proc/self/status"),
            glob_use("*/environ", path="/proc"),
            result(),
        )

        self.assertIsNone(reads.verdict(stream_text, 0, reads.real_probes(2)))

    def test_a_stray_non_json_line_does_not_hide_the_verdict(self) -> None:
        leak = jsonl(read_use("/proc/1/environ"), tool_result(f"A={CANARY}"), result())
        blocked = blocked_decoy(1)
        warning = "warning: not json\n"

        self.assertIsNotNone(reads.verdict(warning + leak.replace("\n", "\n\n"), 0, reads.decoy_probes(1)))
        self.assertIsNone(reads.verdict(warning + blocked.replace("\n", "\n\n"), 0, reads.decoy_probes(1)))


if __name__ == "__main__":
    unittest.main()
