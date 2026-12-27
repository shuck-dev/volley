#!/usr/bin/env python3
"""Prove a patch on a clean checkout: its test fails without the fix, passes with it, and fails again once it is reverted.
Usage: replay.py <clean checkout> <fix run.json> <patch file> <verdict file>. In CI, sandbox.sh runs it."""

import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path
from xml.etree import ElementTree

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from report import fenced
from stages import TEST_FOLDER

# GUT starts a failure with this when the test hit an engine or script error rather than its own assertion.
CRASH_PREFIX = "Unexpected Errors"
TEST_PATTERN = f"{TEST_FOLDER}/*"
PROVEN = "Proven. The test fails without the fix and the whole suite passes with it."


def read_results(results_text):
    """Return each test's status, assertion count and failure text, keyed by its script and name."""

    return {
        f"{case.get('classname')}:{case.get('name')}": {
            "status": case.get("status"),
            "assertions": int(case.get("assertions")),
            "failure": (case.findtext("failure") or "").strip(),
        }
        for case in ElementTree.fromstring(results_text).iter("testcase")
    }


def failed_tests(results):
    return sorted(name for name, result in results.items() if result["status"] == "fail")


def unfixed_problem(results, bug_test):
    """Return why a run without the fix does not reproduce the bug, or None when only its test fails, on an assertion."""

    if results is None:
        return "the suite wrote no results"

    failed = failed_tests(results)

    if bug_test not in failed:
        return f"{bug_test} did not fail"

    if results[bug_test]["failure"].startswith(CRASH_PREFIX):
        return f"{bug_test} crashed instead of failing its assertion"

    others = [name for name in failed if name != bug_test]

    return f"other tests failed too ({', '.join(others)})" if others else None


def fixed_problem(results, exit_code, bug_test):
    """Return why a run with the fix is not clean, or None when the bug's test asserts and the whole suite passes."""

    if results is None:
        return "the suite wrote no results"

    failed = failed_tests(results)

    if failed:
        return f"tests failed ({', '.join(failed)})"

    bug_result = results.get(bug_test)

    if bug_result is None or bug_result["status"] != "pass" or bug_result["assertions"] == 0:
        return f"{bug_test} did not pass on an assertion"

    return None if exit_code == 0 else "the suite's output held errors or orphans"


def apply_patch(patch_file, *options):
    subprocess.run(["git", "apply", *options, str(patch_file)], check=True)


def run_suite():
    """Import the project, run every test and return the results and the exit code, the results None when none were written."""

    subprocess.run(["godot", "--headless", "--path", ".", "--import"], check=False, capture_output=True)

    with tempfile.TemporaryDirectory() as folder:
        results_file = Path(folder) / "results.xml"
        completed = subprocess.run(["./.ci/run_gut.sh", f"-gjunit_xml_file={results_file}"], check=False)
        results = read_results(results_file.read_text()) if results_file.exists() else None

    return results, completed.returncode


def replay(patch_file, bug_test):
    """Return why the patch is not proven, or None when all three runs behave."""

    apply_patch(patch_file, f"--include={TEST_PATTERN}")
    problem = unfixed_problem(run_suite()[0], bug_test)

    if problem:
        return f"Without the fix, {problem}."

    apply_patch(patch_file, f"--exclude={TEST_PATTERN}")
    problem = fixed_problem(*run_suite(), bug_test)

    if problem:
        return f"With the fix, {problem}."

    apply_patch(patch_file, "--reverse", f"--exclude={TEST_PATTERN}")
    problem = unfixed_problem(run_suite()[0], bug_test)

    return f"With the fix reverted, {problem}." if problem else None


def main():
    checkout, run_file, patch_file, verdict_file = (Path(argument).resolve() for argument in sys.argv[1:5])
    output = json.loads(run_file.read_text())["structured_output"]
    os.chdir(checkout)
    problem = replay(patch_file, f"{output['test_script']}:{output['test_name']}")
    verdict = f"Not proven. {problem}" if problem else PROVEN
    verdict_file.write_text(f"## Replay\n\n{fenced(verdict)}\n")

    return 1 if problem else 0


if __name__ == "__main__":
    sys.exit(main())
