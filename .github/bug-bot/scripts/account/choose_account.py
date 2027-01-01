#!/usr/bin/env python3
"""Run a job's preflights on the account whose token the step holds, naming the account for the later steps.
Usage: choose_account.py <preflight>... with ACCOUNT set to main or fallback. Only main can switch."""

import os
import subprocess
import sys
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(SCRIPTS))

from run_stage import stage_environment
from usage_limit import LIMIT_SPENT_EXIT, is_limit_spent, record_both_spent

PROBE_SECONDS = 120
PROBE_COMMAND = [
    "claude",
    "-p",
    "Reply with the word ready.",
    "--output-format",
    "stream-json",
    "--verbose",
    "--setting-sources",
    "user,project",
    "--strict-mcp-config",
    "--tools",
    "",
    "--no-session-persistence",
    "--model",
    "haiku",
    "--max-turns",
    "1",
]


def probe_stream(environment, folder):
    """Return the stream of one tiny call, as far as it got if it ran out of time."""

    try:
        completed = subprocess.run(
            PROBE_COMMAND,
            check=False,
            capture_output=True,
            text=True,
            env=environment,
            cwd=folder,
            timeout=PROBE_SECONDS,
        )
    except subprocess.TimeoutExpired as expired:
        # The partial output of an expired run stays as bytes.
        return (expired.stdout or b"").decode(errors="replace")

    return completed.stdout


def run_preflights(names):
    """Run each preflight in turn and return the first failing exit code, or 0."""

    for name in names:
        code = subprocess.run(
            [sys.executable, str(SCRIPTS / "preflight" / f"{name}.py")], check=False
        ).returncode

        if code:
            return code

    return 0


def name_account(account):
    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write(f"account={account}\n")


def switch_to_fallback():
    print(
        "The main account has spent its usage limit, so this job runs on the fallback account.",
        flush=True,
    )
    name_account("fallback")

    return 0


def main():
    on_main = os.environ["ACCOUNT"] == "main"

    if on_main:
        environment = stage_environment(os.environ["VOLLEY_AI_DIR"])

        if is_limit_spent(probe_stream(environment, os.environ["STAGED_DIR"])):
            return switch_to_fallback()

    code = run_preflights(sys.argv[1:])

    if code == LIMIT_SPENT_EXIT and on_main:
        return switch_to_fallback()

    if code == LIMIT_SPENT_EXIT:
        record_both_spent()

    if on_main and not code:
        name_account("main")

    return 1 if code else 0


if __name__ == "__main__":
    sys.exit(main())
