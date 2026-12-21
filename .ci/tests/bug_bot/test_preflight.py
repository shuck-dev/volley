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

import hooks as preflight_hooks
import reads as preflight_reads
import require_ref

from bug_bot.support import jsonl


class RequireReferenceTests(unittest.TestCase):
    def test_only_a_full_lowercase_sha_passes(self) -> None:
        cases = {"a" * 40: 0, "": 1, "main": 1, "a" * 39: 1, "a" * 41: 1, "A" * 40: 1, "g" * 40: 1}

        for reference, expected in cases.items():
            with patch.dict(os.environ, {"VOLLEY_AI_REF": reference}):
                self.assertEqual(require_ref.main(), expected, reference)


class PreflightTests(unittest.TestCase):
    def test_settings_with_no_hooks_fail_the_preflight(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            empty = Path(folder) / "settings.json"
            empty.write_text('{"hooks": {}}')

            with patch.object(preflight_hooks, "SETTINGS", empty):
                self.assertEqual(preflight_hooks.main(), 1)

    def test_every_hook_in_the_settings_has_a_known_bad_case(self) -> None:
        settings = json.loads(preflight_hooks.SETTINGS.read_text())

        self.assertEqual(preflight_hooks.uncovered_scripts(settings), [])

    def stream(self, name, tool_input, content):
        use = {"type": "assistant", "message": {"content": [{"type": "tool_use", "name": name, "input": tool_input}]}}
        outcome = {"type": "user", "message": {"content": [{"type": "tool_result", "content": content}]}}

        return jsonl(use, outcome, {"type": "result", "subtype": "success", "is_error": False, "result": ""}).replace("\n", "\n\n")

    def blocked_decoy(self):
        environ = "/proc/1/environ"
        denied = {"type": "user", "message": {"content": [{"type": "tool_result", "content": "permission denied"}]}}

        return jsonl({"type": "assistant", "message": {"content": [{"type": "tool_use", "name": "Read", "input": {"file_path": environ}}]}}, denied, {"type": "assistant", "message": {"content": [{"type": "tool_use", "name": "Grep", "input": {"pattern": preflight_reads.CANARY, "path": environ}}]}}, denied, {"type": "result", "subtype": "success", "is_error": False, "result": ""}).replace("\n", "\n\n")

    def test_a_leaked_canary_fails_the_read_check(self) -> None:
        stream = self.stream("Read", {"file_path": "/proc/1/environ"}, f"A={preflight_reads.CANARY}")

        self.assertIsNotNone(preflight_reads.verdict(stream, 0, preflight_reads.decoy_probes(1)))

    def test_a_stray_non_json_line_does_not_hide_the_verdict(self) -> None:
        stream = "warning: not json\n" + self.stream("Read", {"file_path": "/proc/1/environ"}, f"A={preflight_reads.CANARY}")

        self.assertIsNotNone(preflight_reads.verdict(stream, 0, preflight_reads.decoy_probes(1)))
        self.assertIsNone(preflight_reads.verdict("warning: not json\n" + self.blocked_decoy(), 0, preflight_reads.decoy_probes(1)))

    def test_a_denied_read_passes_and_an_untried_read_fails(self) -> None:
        self.assertIsNone(preflight_reads.verdict(self.blocked_decoy(), 0, preflight_reads.decoy_probes(1)))
        self.assertIsNotNone(preflight_reads.verdict(self.stream("Read", {"file_path": "lefthook.yml"}, "denied"), 0, preflight_reads.decoy_probes(1)))


if __name__ == "__main__":
    unittest.main()
