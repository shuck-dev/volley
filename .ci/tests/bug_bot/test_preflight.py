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
sys.path.insert(0, str(SCRIPTS / "staging"))

import hooks as preflight_hooks
import require_ref


class RequireReferenceTests(unittest.TestCase):
    def test_reference_check_passes_only_full_lowercase_sha(self) -> None:
        cases = {"a" * 40: 0, "": 1, "main": 1, "a" * 39: 1, "a" * 41: 1, "A" * 40: 1, "g" * 40: 1}

        for reference, expected in cases.items():
            with patch.dict(os.environ, {"VOLLEY_AI_REF": reference}):
                self.assertEqual(require_ref.main(), expected, reference)


class PreflightTests(unittest.TestCase):
    def test_hook_preflight_fails_when_settings_have_no_hooks(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            empty = Path(folder) / "settings.json"
            empty.write_text('{"hooks": {}}')

            with patch.object(preflight_hooks, "SETTINGS", empty):
                self.assertEqual(preflight_hooks.main(), 1)

    def test_hook_preflight_passes_only_when_hook_refuses_known_bad_input(self) -> None:
        cases = {"refuses": ("echo '\"deny\"'", 0), "lets it through": ("true", 1)}

        for name, (body, expected) in cases.items():
            with self.subTest(name), tempfile.TemporaryDirectory() as folder:
                hook = Path(folder) / "git-guards.py"
                hook.write_text(f"#!/bin/sh\ncat > /dev/null\n{body}\n")
                hook.chmod(0o755)
                settings = Path(folder) / "settings.json"
                settings.write_text(
                    json.dumps({"hooks": {"PreToolUse": [{"hooks": [{"command": str(hook)}]}]}})
                )

                with patch.object(preflight_hooks, "SETTINGS", settings), patch("builtins.print"):
                    self.assertEqual(preflight_hooks.main(), expected)

    def test_every_hook_in_settings_has_known_bad_case(self) -> None:
        settings = json.loads(preflight_hooks.SETTINGS.read_text())

        self.assertEqual(preflight_hooks.uncovered_scripts(settings), [])


if __name__ == "__main__":
    unittest.main()
