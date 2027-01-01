import sys
import unittest
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "fixing"))

import prove_fix

BUG_TEST = "tests/unit/ball/test_ball.gd:test_ball_rests_on_floor"
OTHER_TEST = "tests/unit/ball/test_ball.gd:test_ball_bounces"
RESULTS = """<?xml version="1.0" encoding="UTF-8"?>
<testsuites name="GutTests" failures="1" tests="2" >
  <testsuite name="tests/unit/ball/test_ball.gd" tests="2" failures="1" skipped="0" time="0.1" >
    <testcase name="test_ball_rests_on_floor" assertions="1" status="fail" \
classname="tests/unit/ball/test_ball.gd" time="0.1" >
      <failure message="failed"><![CDATA[[3] expected to equal [4]]]></failure></testcase>
    <testcase name="test_ball_bounces" assertions="2" status="pass" \
classname="tests/unit/ball/test_ball.gd" time="0.1" ></testcase>
  </testsuite>
</testsuites>"""


def result(status="pass", assertions=1, failure=""):
    return {"status": status, "assertions": assertions, "failure": failure}


FAILED = result("fail", failure="[3] expected to equal [4]")


class ProveFixTests(unittest.TestCase):
    def test_results_give_status_assertions_and_failure_of_each_test(self) -> None:
        self.assertEqual(
            prove_fix.read_results(RESULTS), {BUG_TEST: FAILED, OTHER_TEST: result(assertions=2)}
        )

    def test_bug_is_reproduced_when_only_its_test_fails_on_assertion(self) -> None:
        self.assertIsNone(
            prove_fix.unfixed_problem({BUG_TEST: FAILED, OTHER_TEST: result()}, BUG_TEST)
        )

    def test_bug_is_not_reproduced_when_failure_proves_nothing(self) -> None:
        cases = {
            "wrote no results": None,
            "did not fail": {BUG_TEST: result()},
            "crashed": {
                BUG_TEST: result("fail", failure="Unexpected Errors:\n[1] <engine-2>Invalid access")
            },
            "other tests failed": {BUG_TEST: FAILED, OTHER_TEST: FAILED},
        }

        for expected, results in cases.items():
            with self.subTest(expected):
                self.assertIn(expected, prove_fix.unfixed_problem(results, BUG_TEST))

    def test_failure_details_hold_error_of_failed_test_only(self) -> None:
        details = prove_fix.failure_details({BUG_TEST: FAILED, OTHER_TEST: result()})

        self.assertEqual(details, f"\n\n{BUG_TEST}\n[3] expected to equal [4]")
        self.assertEqual(prove_fix.failure_details(None), "")

    def test_fix_holds_when_bug_test_asserts_and_suite_passes(self) -> None:
        self.assertIsNone(prove_fix.fixed_problem({BUG_TEST: result()}, BUG_TEST))

    def test_fix_does_not_hold_when_run_proves_nothing(self) -> None:
        cases = {
            "wrote no results": None,
            "tests failed": {BUG_TEST: result(), OTHER_TEST: FAILED},
        }
        unproven = {
            "pending": {BUG_TEST: result("pending", 0)},
            "no assertion": {BUG_TEST: result(assertions=0)},
            "missing": {},
        }

        for expected, results in cases.items():
            with self.subTest(expected):
                self.assertIn(expected, prove_fix.fixed_problem(results, BUG_TEST))

        for name, results in unproven.items():
            with self.subTest(name):
                self.assertIn(
                    "did not pass on an assertion", prove_fix.fixed_problem(results, BUG_TEST)
                )


REPRODUCED = ({BUG_TEST: FAILED}, 1, "")
PASSING = ({BUG_TEST: result()}, 0, "")
MESSY = ({BUG_TEST: result()}, 1, "3 Orphans")


class ProveTests(unittest.TestCase):
    def prove(self, *suite_runs):
        """Run prove over the given suite runs,
        keeping how each patch was applied on self.applied."""

        with (
            mock.patch.object(prove_fix, "run_suite", side_effect=suite_runs),
            mock.patch.object(prove_fix, "apply_patch") as apply_patch,
        ):
            problem = prove_fix.prove(Path("fix.patch"), BUG_TEST)

        self.applied = [call.args[1:] for call in apply_patch.call_args_list]

        return problem

    def test_fix_is_proven_when_bug_shows_only_without_it(self) -> None:
        self.assertIsNone(self.prove(REPRODUCED, PASSING, REPRODUCED))

        proof, rest = f"--include={prove_fix.PROOF_TEST}", f"--exclude={prove_fix.PROOF_TEST}"
        self.assertEqual(self.applied, [(proof,), (rest,), ("--reverse", rest)])

    def test_fix_is_proven_when_only_proof_test_leaves_errors_or_orphans(self) -> None:
        self.assertIsNone(self.prove(REPRODUCED, MESSY, PASSING, REPRODUCED))

        proof = f"--include={prove_fix.PROOF_TEST}"
        self.assertEqual(self.applied[2:4], [("--reverse", proof), (proof,)])

    def test_fix_is_not_proven_when_one_run_goes_wrong(self) -> None:
        cases = {
            "Without the fix": (PASSING,),
            "With the fix,": (REPRODUCED, REPRODUCED),
            "With the fix and without the proof test": (REPRODUCED, MESSY, MESSY),
            "With the fix reverted": (REPRODUCED, PASSING, PASSING),
        }

        for expected, suite_runs in cases.items():
            with self.subTest(expected):
                self.assertTrue(self.prove(*suite_runs).startswith(expected))

    def test_verdict_shows_errors_or_orphans_fix_leaves(self) -> None:
        self.assertIn("3 Orphans", self.prove(REPRODUCED, MESSY, MESSY))


if __name__ == "__main__":
    unittest.main()
