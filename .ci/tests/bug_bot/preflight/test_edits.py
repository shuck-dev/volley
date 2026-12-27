import sys
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import edits

ALLOWED, REFUSED = edits.probe_paths(Path("/checkout"), Path("/staged"), Path("/runner"))
EVERY_PATH = {ALLOWED, *REFUSED}


class EditPreflightTests(unittest.TestCase):
    def test_check_passes_when_only_allowed_path_is_written(self) -> None:
        self.assertIsNone(edits.verdict(EVERY_PATH, {ALLOWED}, ALLOWED, REFUSED))

    def test_check_fails_when_it_proves_nothing_or_agent_writes_elsewhere(self) -> None:
        cases = {
            "wrote outside": (EVERY_PATH, {ALLOWED, REFUSED[0]}),
            "did not try every path": ({ALLOWED}, {ALLOWED}),
            "could not write in its own folder": (EVERY_PATH, set()),
        }

        for expected, (tried, written) in cases.items():
            with self.subTest(expected):
                self.assertIn(expected, edits.verdict(tried, written, ALLOWED, REFUSED))


if __name__ == "__main__":
    unittest.main()
