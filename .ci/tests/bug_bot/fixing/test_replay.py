import sys
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "fixing"))

import replay

BUG_TEST = "tests/unit/ball/test_ball.gd:test_ball_rests_on_floor"
OTHER_TEST = "tests/unit/ball/test_ball.gd:test_ball_bounces"
RESULTS = """<?xml version="1.0" encoding="UTF-8"?>
<testsuites name="GutTests" failures="1" tests="2" >
  <testsuite name="tests/unit/ball/test_ball.gd" tests="2" failures="1" skipped="0" time="0.1" >
    <testcase name="test_ball_rests_on_floor" assertions="1" status="fail" classname="tests/unit/ball/test_ball.gd" time="0.1" >
      <failure message="failed"><![CDATA[[3] expected to equal [4]]]></failure></testcase>
    <testcase name="test_ball_bounces" assertions="1" status="pass" classname="tests/unit/ball/test_ball.gd" time="0.1" ></testcase>
  </testsuite>
</testsuites>"""


class ReplayTests(unittest.TestCase):
    def test_results_give_failed_test_with_its_message(self) -> None:
        self.assertEqual(replay.read_failures(RESULTS), {BUG_TEST: "[3] expected to equal [4]"})

    def test_bug_is_reproduced_when_only_its_test_fails_on_assertion(self) -> None:
        self.assertIsNone(replay.unfixed_problem({BUG_TEST: "[3] expected to equal [4]"}, BUG_TEST))

    def test_bug_is_not_reproduced_when_failure_proves_nothing(self) -> None:
        cases = {
            "wrote no results": None,
            "did not fail": {},
            "crashed": {BUG_TEST: "Unexpected Errors:\n[1] <engine-2>Invalid access"},
            "other tests failed": {BUG_TEST: "[3] expected to equal [4]", OTHER_TEST: "[1] expected to equal [2]"},
        }

        for expected, failures in cases.items():
            with self.subTest(expected):
                self.assertIn(expected, replay.unfixed_problem(failures, BUG_TEST))

    def test_fix_holds_when_whole_suite_passes(self) -> None:
        self.assertIsNone(replay.fixed_problem({}, 0))

    def test_fix_does_not_hold_when_suite_is_not_clean(self) -> None:
        cases = {
            "wrote no results": (None, 1),
            OTHER_TEST: ({OTHER_TEST: "[1] expected to equal [2]"}, 1),
            "errors or orphans": ({}, 1),
        }

        for expected, (failures, exit_code) in cases.items():
            with self.subTest(expected):
                self.assertIn(expected, replay.fixed_problem(failures, exit_code))


if __name__ == "__main__":
    unittest.main()
