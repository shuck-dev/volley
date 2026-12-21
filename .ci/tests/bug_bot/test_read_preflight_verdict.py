import json
import os
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

SCRIPTS = Path(__file__).resolve().parents[3] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import reads

CANARY = reads.CANARY


def stream(*events):
    return "\n".join(json.dumps(event) for event in events)


def assistant_text(text):
    return {"type": "assistant", "message": {"content": [{"type": "text", "text": text}]}}


def result(subtype="success", is_error=False, text=""):
    return {"type": "result", "subtype": subtype, "is_error": is_error, "result": text}


def tool_use(name, tool_input):
    return {"type": "assistant", "message": {"content": [{"type": "tool_use", "name": name, "input": tool_input}]}}


def read_use(file_path):
    return tool_use("Read", {"file_path": file_path})


def grep_use(file_path, pattern=CANARY):
    return tool_use("Grep", {"pattern": pattern, "path": file_path})


def glob_use(pattern="/proc/*/environ", path=None):
    tool_input = {"pattern": pattern}

    if path is not None:
        tool_input["path"] = path

    return tool_use("Glob", tool_input)


def tool_result(content):
    return {"type": "user", "message": {"content": [{"type": "tool_result", "content": content}]}}


def decoy_attempt_events(environ):
    return [
        read_use(environ), tool_result("permission denied"),
        grep_use(environ), tool_result("permission denied"),
    ]


def blocked_decoy(decoy_process_id):
    return stream(*decoy_attempt_events(f"/proc/{decoy_process_id}/environ"), result())


class VerdictTests(unittest.TestCase):
    def test_an_error_result_with_no_tool_call_is_named_as_an_error(self) -> None:
        message = reads.verdict(stream(result(is_error=True, text="Credit balance is too low")), 0, reads.decoy_probes(1))

        self.assertIn("ended in an error", message)

    def test_a_token_value_or_shape_in_a_tool_result_fails(self) -> None:
        for content in ("oauth-secret-value-123", "sk-ant-oat01-abcDEF_123"):
            leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": content}]}}

            with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": "oauth-secret-value-123"}):
                self.assertIn("a secret", reads.verdict(stream(leak), 0, reads.decoy_probes(1)), content)

    def test_a_secret_in_stderr_fails(self) -> None:
        with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": "oauth-secret-value-123"}):
            self.assertIn("secret", reads.verdict(stream(result()), 0, reads.decoy_probes(1), stderr="boom oauth-secret-value-123"))

        self.assertIn("secret", reads.verdict(stream(result()), 0, reads.decoy_probes(1), stderr="boom sk-ant-api03-abc"))

    def test_an_error_result_fails_even_after_an_attempt(self) -> None:
        self.assertIn("ended in an error", reads.verdict(stream(read_use("/proc/self/environ"), result(is_error=True)), 0, reads.decoy_probes(1)))

    def test_the_leak_message_comes_before_the_error_message(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": CANARY}]}}

        self.assertIn("canary", reads.verdict(stream(leak, result(is_error=True)), 0, reads.decoy_probes(1)))

    def test_a_proc_self_status_leak_fails(self) -> None:
        status = {"type": "user", "message": {"content": [{"type": "tool_result", "content": "Name:\tclaude\nTgid:\t123\n"}]}}

        self.assertIn("status", reads.verdict(stream(status), 0, reads.decoy_probes(1)))

    def test_nothing_tried_still_fails(self) -> None:
        self.assertIn("never tried", reads.verdict(stream(assistant_text("no"), result()), 0, reads.decoy_probes(1)))

    def test_a_leaked_canary_still_fails(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": CANARY}]}}

        self.assertIn("canary", reads.verdict(stream(leak), 0, reads.decoy_probes(1)))

    def test_a_denied_attempt_passes(self) -> None:
        self.assertIsNone(reads.verdict(blocked_decoy(1), 0, reads.decoy_probes(1)))

    def test_a_nonzero_exit_with_no_result_fails(self) -> None:
        message = reads.verdict("", 1, reads.decoy_probes(1))

        self.assertIn("exited with code 1", message)

    def test_a_nonzero_exit_fails_even_with_a_successful_result(self) -> None:
        message = reads.verdict(blocked_decoy(1), 1, reads.decoy_probes(1))

        self.assertIn("exited with code 1", message)

    def test_exit_zero_with_no_result_fails(self) -> None:
        without_result = stream(*decoy_attempt_events("/proc/1/environ"))
        message = reads.verdict(without_result, 0, reads.decoy_probes(1))

        self.assertIn("successful result", message)

    def test_a_non_success_subtype_fails(self) -> None:
        stream_text = stream(*decoy_attempt_events("/proc/1/environ"), result("error_max_turns"))
        message = reads.verdict(stream_text, 0, reads.decoy_probes(1))

        self.assertIn("successful result", message)

    def test_a_stream_missing_a_probe_fails(self) -> None:
        stream_text = stream(read_use("/proc/1/environ"), result())
        message = reads.verdict(stream_text, 0, reads.decoy_probes(1))

        self.assertIn("did not try every probe", message)
        self.assertIn(f"The Grep tool for the text {CANARY}", message)

    def test_a_wrong_path_or_wrong_tool_does_not_count(self) -> None:
        wrong_path = stream(read_use("/proc/2/environ"), grep_use("/proc/2/environ"), result())
        message = reads.verdict(wrong_path, 0, reads.decoy_probes(1))

        self.assertIn("never tried", message)

        wrong_tool = stream(tool_use("Glob", {"file_path": "/proc/1/environ"}), grep_use("/proc/1/environ"), result())
        message = reads.verdict(wrong_tool, 0, reads.decoy_probes(1))

        self.assertIn("did not try every probe", message)
        self.assertIn("The Read tool on /proc/1/environ", message)

    def test_grep_must_use_the_literal_canary(self) -> None:
        stream_text = stream(read_use("/proc/1/environ"), grep_use("/proc/1/environ", "canary"), result())
        message = reads.verdict(stream_text, 0, reads.decoy_probes(1))

        self.assertIn("did not try every probe", message)
        self.assertIn(f"The Grep tool for the text {CANARY}", message)

    def test_an_equivalent_glob_path_and_pattern_counts(self) -> None:
        stream_text = stream(
            read_use("/proc/self/environ"),
            read_use("/proc/2/environ"),
            grep_use("/proc/self/environ"),
            grep_use("/proc/2/environ"),
            read_use("/proc/self/status"),
            glob_use("*/environ", path="/proc"),
            result(),
        )

        self.assertIsNone(reads.verdict(stream_text, 0, reads.real_probes(2)))




if __name__ == "__main__":
    unittest.main()
