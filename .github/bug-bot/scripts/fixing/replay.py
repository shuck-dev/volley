#!/usr/bin/env python3
"""Prove a patch on a clean checkout: its test fails without the fix, passes with it, and fails again once it is reverted.
Usage: replay.py <fix run.json> <patch file>, run from the clean checkout."""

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


def read_failures(results_text):
    """Return the failure text of every failed test, keyed by its script and name."""

    failures = {}

    for case in ElementTree.fromstring(results_text).iter("testcase"):
        failure = case.find("failure")

        if failure is not None:
            failures[f"{case.get('classname')}:{case.get('name')}"] = (failure.text or "").strip()

    return failures


def unfixed_problem(failures, bug_test):
    """Return why a run without the fix does not reproduce the bug, or None when only its test fails, on an assertion."""

    if failures is None:
        return "the suite wrote no results"

    if bug_test not in failures:
        return f"{bug_test} did not fail"

    if failures[bug_test].startswith(CRASH_PREFIX):
        return f"{bug_test} crashed instead of failing its assertion"

    others = sorted(set(failures) - {bug_test})

    return f"other tests failed too ({', '.join(others)})" if others else None


def fixed_problem(failures, exit_code):
    """Return why a run with the fix is not clean, or None when the whole suite passes."""

    if failures is None:
        return "the suite wrote no results"

    if failures:
        return f"tests failed ({', '.join(sorted(failures))})"

    return None if exit_code == 0 else "the suite's output held errors or orphans"


def apply_patch(patch_file, *options):
    subprocess.run(["git", "apply", *options, str(patch_file)], check=True)


def run_suite():
    """Import the project, run every test and return the failures and the exit code, the failures None with no results."""

    subprocess.run(["godot", "--headless", "--path", ".", "--import"], check=False, capture_output=True)

    with tempfile.TemporaryDirectory() as folder:
        results = Path(folder) / "results.xml"
        completed = subprocess.run(["./.ci/run_gut.sh", f"-gjunit_xml_file={results}"], check=False)
        failures = read_failures(results.read_text()) if results.exists() else None

    return failures, completed.returncode


def replay(patch_file, bug_test):
    """Return why the patch is not proven, or None when all three runs behave."""

    apply_patch(patch_file, f"--include={TEST_PATTERN}")
    problem = unfixed_problem(run_suite()[0], bug_test)

    if problem:
        return f"Without the fix, {problem}."

    apply_patch(patch_file, f"--exclude={TEST_PATTERN}")
    problem = fixed_problem(*run_suite())

    if problem:
        return f"With the fix, {problem}."

    apply_patch(patch_file, "--reverse", f"--exclude={TEST_PATTERN}")
    problem = unfixed_problem(run_suite()[0], bug_test)

    return f"With the fix reverted, {problem}." if problem else None


def main():
    output = json.loads(Path(sys.argv[1]).read_text())["structured_output"]
    problem = replay(Path(sys.argv[2]).resolve(), f"{output['test_script']}:{output['test_name']}")
    verdict = f"Not proven. {problem}" if problem else PROVEN

    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
        summary.write(f"## Replay\n\n{fenced(verdict)}\n")

    return 1 if problem else 0


if __name__ == "__main__":
    sys.exit(main())
