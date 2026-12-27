import sys
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "fixing"))

import hand_off


def make_run(outcome="hand_off", headless_reproducible=True):
    return {
        "withheld": False,
        "structured_output": {"outcome": outcome, "headless_reproducible": headless_reproducible},
    }


class HandOffTests(unittest.TestCase):
    def test_bug_goes_to_fix_stage_when_diagnosis_hands_it_off(self) -> None:
        self.assertTrue(hand_off.is_handed_off(make_run()))

    def test_bug_stays_diagnosed_only_when_fix_cannot_be_proven(self) -> None:
        cases = {
            "diagnosis only": make_run(outcome="diagnosis"),
            "no headless test": make_run(headless_reproducible=False),
            "no answer": {"withheld": False, "structured_output": None},
            "withheld": {"withheld": True, "structured_output": None},
        }

        for name, run in cases.items():
            with self.subTest(name):
                self.assertFalse(hand_off.is_handed_off(run))


if __name__ == "__main__":
    unittest.main()
