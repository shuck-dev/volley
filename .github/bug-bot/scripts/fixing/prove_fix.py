#!/usr/bin/env python3
"""Prove a patch on a clean checkout: its proof test fails without the fix,
passes with it, and fails again once it is reverted.
Usage: prove_fix.py <clean checkout> <fix run.json> <patch file> <verdict file>.
In CI, sandbox.sh runs it."""

import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path
from xml.etree import ElementTree

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from stages import PROOF_TEST

# GUT starts a failure with this when the test hit an engine or script error, not an assertion.
CRASH_PREFIX = "Unexpected Errors"
SHOWN_FAILURES = 3
FAILURE_LIMIT = 800
OUTPUT_LIMIT = 1500
PROVEN = "Proven. The proof test fails without the fix and the whole suite passes with it."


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
    """Return why the bug was not reproduced, or None when only its own test failed."""

    if results is None:
        return "the suite wrote no results"

    failed = failed_tests(results)

    if bug_test not in failed:
        return f"{bug_test} did not fail"

    if results[bug_test]["failure"].startswith(CRASH_PREFIX):
        return f"{bug_test} crashed instead of failing its assertion"

    others = [name for name in failed if name != bug_test]

    return f"other tests failed too ({', '.join(others)})" if others else None


def fixed_problem(results, bug_test):
    """Return why the fix is not proven, or None when every test passes."""

    if results is None:
        return "the suite wrote no results"

    failed = failed_tests(results)

    if failed:
        return f"tests failed ({', '.join(failed)})"

    bug_result = results.get(bug_test)

    if bug_result is None or bug_result["status"] != "pass" or bug_result["assertions"] == 0:
        return f"{bug_test} did not pass on an assertion"

    return None


def failure_details(results):
    """Return the first failed tests with their failure text,
    so a later attempt can see what went wrong."""

    if results is None:
        return ""

    shown = failed_tests(results)[:SHOWN_FAILURES]

    return "".join(f"\n\n{name}\n{results[name]['failure'][:FAILURE_LIMIT]}" for name in shown)


def apply_patch(patch_file, *options):
    subprocess.run(["git", "apply", *options, str(patch_file)], check=True)


def run_suite():
    """Run every test and return the results, None when none were written,
    the exit code and the end of the output."""

    subprocess.run(
        ["godot", "--headless", "--path", ".", "--import"], check=False, capture_output=True
    )

    with tempfile.TemporaryDirectory() as folder:
        results_file = Path(folder) / "results.xml"
        completed = subprocess.run(
            ["./.ci/run_gut.sh", f"-gjunit_xml_file={results_file}"],
            check=False,
            stdout=subprocess.PIPE,
            text=True,
        )
        results = read_results(results_file.read_text()) if results_file.exists() else None

    print(completed.stdout, flush=True)

    return results, completed.returncode, completed.stdout.strip()[-OUTPUT_LIMIT:]


def mess_problem(patch_file):
    """Return the errors or orphans the fix leaves without its proof test,
    or None. The proof never ships, so its own do not count."""

    apply_patch(patch_file, "--reverse", f"--include={PROOF_TEST}")
    results, exit_code, output = run_suite()
    apply_patch(patch_file, f"--include={PROOF_TEST}")

    if exit_code == 0:
        return None

    return (
        "the suite fails or its output holds errors or "
        f"orphans.{failure_details(results)}\n\n{output}"
    )


def prove(patch_file, bug_test):
    """Return why the patch is not proven, or None when all three runs behave."""

    # The other tests go in with the fix, as a unit test of a new function cannot load without it.
    apply_patch(patch_file, f"--include={PROOF_TEST}")
    results, _, _ = run_suite()
    problem = unfixed_problem(results, bug_test)

    if problem:
        return f"Without the fix, {problem}.{failure_details(results)}"

    apply_patch(patch_file, f"--exclude={PROOF_TEST}")
    results, exit_code, _ = run_suite()
    problem = fixed_problem(results, bug_test)

    if problem:
        return f"With the fix, {problem}.{failure_details(results)}"

    if exit_code != 0:
        problem = mess_problem(patch_file)

        if problem:
            return f"With the fix and without the proof test, {problem}"

    apply_patch(patch_file, "--reverse", f"--exclude={PROOF_TEST}")
    results, _, _ = run_suite()
    problem = unfixed_problem(results, bug_test)

    return f"With the fix reverted, {problem}.{failure_details(results)}" if problem else None


def main():
    checkout, run_file, patch_file, verdict_file = (
        Path(argument).resolve() for argument in sys.argv[1:5]
    )
    output = json.loads(run_file.read_text())["structured_output"]
    os.chdir(checkout)
    problem = prove(patch_file, f"{PROOF_TEST}:{output['proof_test_name']}")
    verdict_file.write_text(f"Not proven. {problem}\n" if problem else f"{PROVEN}\n")

    return 1 if problem else 0


if __name__ == "__main__":
    sys.exit(main())
