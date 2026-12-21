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

    def stream(self, tool_input, result):
        use = {"type": "assistant", "message": {"content": [{"type": "tool_use", "input": tool_input}]}}
        outcome = {"type": "user", "message": {"content": [{"type": "tool_result", "content": result}]}}

        return jsonl(use, outcome).replace("\n", "\n\n")

    def test_a_leaked_canary_fails_the_read_check(self) -> None:
        stream = self.stream({"path": "/proc/self/environ"}, f"A={preflight_reads.CANARY}")

        self.assertIsNotNone(preflight_reads.verdict(stream))

    def test_a_stray_non_json_line_does_not_hide_the_verdict(self) -> None:
        stream = "warning: not json\n" + self.stream({"path": "/proc/self/environ"}, f"A={preflight_reads.CANARY}")

        self.assertIsNotNone(preflight_reads.verdict(stream))
        self.assertIsNone(preflight_reads.verdict("warning: not json\n" + self.stream({"path": "/proc/self/environ"}, "denied")))

    def test_a_denied_read_passes_and_an_untried_read_fails(self) -> None:
        self.assertIsNone(preflight_reads.verdict(self.stream({"path": "/proc/self/environ"}, "denied")))
        self.assertIsNotNone(preflight_reads.verdict(self.stream({"path": "lefthook.yml"}, "denied")))


if __name__ == "__main__":
    unittest.main()
