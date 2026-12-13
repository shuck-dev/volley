#!/usr/bin/env python3
"""Run the GUT suite on the Godot on PATH and print the outcome as one JSON line.

The version check workflow runs this in its compat job, on the newest Godot, with the
repo's current addons. The suite runs through .ci/gut.sh, as test.yml does, and not through
run_gut.sh, whose output gate hides the summary when it trips. A failing suite is a result,
not an error, so the exit code stays 0.

check_versions.py imports decode_result and describe_result to put the outcome in the issue.

Run from the repo root: godot_compat.py
"""

import json
import os
import re
import subprocess
import sys
from dataclasses import dataclass

IMPORT_TIMEOUT_SECONDS = 600
SUITE_TIMEOUT_SECONDS = 1500
MAX_NAMES = 5
COULD_NOT_RUN = "could not run"

ANSI_ESCAPE = re.compile(r"\x1b\[[0-9;]*m")
TOTAL_LINE = re.compile(
    r"^(Tests|Passing Tests|Failing Tests)\s+([0-9]+)\s*$", re.MULTILINE | re.ASCII
)
FAILING_TEST_LINE = re.compile(r"^\s*- ([A-Za-z0-9_]+)\s*$", re.MULTILINE)
IDENTIFIER = re.compile(r"^[A-Za-z0-9_]{1,100}$")
MAX_COUNT = 10_000_000


@dataclass(frozen=True)
class CompatResult:
    status: str
    tests: int = 0
    failing: int = 0
    names: tuple[str, ...] = ()


def parse_gut_output(output: str, exit_code: int) -> CompatResult:
    plain = ANSI_ESCAPE.sub("", output)
    totals = {label: int(count) for label, count in TOTAL_LINE.findall(plain)}

    if totals.get("Tests", 0) == 0:
        return CompatResult(COULD_NOT_RUN)

    failing = totals.get("Failing Tests", 0)

    if failing > 0:
        names = tuple(FAILING_TEST_LINE.findall(plain)[:MAX_NAMES])

        return CompatResult("failed", totals["Tests"], failing, names)

    if exit_code != 0:
        # No failing tests, yet GUT exited non-zero, for example on a before_all assert.
        return CompatResult("failed", totals["Tests"], 0)

    return CompatResult("passed", totals["Tests"])


def run_suite() -> CompatResult:
    try:
        subprocess.run(
            ["godot", "--headless", "--path", ".", "--import"],
            capture_output=True,
            timeout=IMPORT_TIMEOUT_SECONDS,
            check=False,
        )
        completed = subprocess.run(
            ["./.ci/gut.sh"],
            capture_output=True,
            text=True,
            timeout=SUITE_TIMEOUT_SECONDS,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        return CompatResult(COULD_NOT_RUN)

    return parse_gut_output(completed.stdout + completed.stderr, completed.returncode)


def encode_result(result: CompatResult) -> str:
    return json.dumps(
        {
            "status": result.status,
            "tests": result.tests,
            "failing": result.failing,
            "names": list(result.names),
        }
    )


def is_count(value: object) -> bool:
    return (
        isinstance(value, int)
        and not isinstance(value, bool)
        and 0 <= value <= MAX_COUNT
    )


def decode_result(text: str) -> CompatResult:
    """Parse the job output, which is untrusted text; anything unexpected reads as could not run."""
    try:
        data = json.loads(text)
        names = data["names"]
        valid = (
            data["status"] in ("passed", "failed")
            and is_count(data["tests"])
            and (data["status"] == "failed" or data["tests"] > 0)
            and is_count(data["failing"])
            and isinstance(names, list)
            and len(names) <= MAX_NAMES
            and all(
                isinstance(name, str) and IDENTIFIER.fullmatch(name) for name in names
            )
        )
    except (ValueError, TypeError, KeyError):
        return CompatResult(COULD_NOT_RUN)

    if not valid:
        return CompatResult(COULD_NOT_RUN)

    return CompatResult(data["status"], data["tests"], data["failing"], tuple(names))


def describe_result(result: CompatResult) -> str:
    if result.status == "passed":
        return f"passed ({result.tests} tests)"

    if result.status == "failed" and result.failing == 0:
        return "failed (the run exited non-zero with no failing test)"

    if result.status == "failed":
        names = ", ".join(f"`{name}`" for name in result.names)
        listing = f": {names}" if names else ""

        return f"failed ({result.failing} failing{listing})"

    return COULD_NOT_RUN


def write_github_output(line: str) -> None:
    path = os.environ.get("GITHUB_OUTPUT")

    if not path:
        return

    with open(path, "a", encoding="utf-8") as output_file:
        output_file.write(line + "\n")


def main() -> int:
    encoded = encode_result(run_suite())
    print(encoded)
    write_github_output(f"result={encoded}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
