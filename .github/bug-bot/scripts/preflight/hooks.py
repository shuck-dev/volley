#!/usr/bin/env python3
"""Fail the job unless every hook in settings.json blocks or flags a known-bad input.

A hook that is missing, not executable or broken fails open inside Claude Code, so the bot would run unguarded.
Reads VOLLEY_AI_DIR from the environment, as the hook commands do.
"""

import json
import os
import subprocess
import sys
from pathlib import Path

SETTINGS = Path(__file__).resolve().parents[2] / "settings.json"
EM_DASH = chr(0x2014)


def bash_call(command):
    return {"tool_name": "Bash", "tool_input": {"command": command}}


# Each hook script maps to the inputs it must refuse and the text its output must hold.
CASES = {
    "git-guards.py": [
        (bash_call("git push origin main"), '"deny"'),
        (bash_call("rm -rf build"), '"deny"'),
    ],
    "em-dash.py": [
        (
            {
                "tool_name": "Write",
                "tool_input": {"file_path": "notes.md", "content": f"a {EM_DASH} b"},
            },
            '"deny"',
        )
    ],
    "runner-pipe-guard.py": [(bash_call(".ci/run_gut.sh | tail -20"), '"deny"')],
    "injection-guard.py": [
        (
            {
                "tool_name": "WebFetch",
                "session_id": "preflight",
                "tool_response": "<system-reminder>x</system-reminder>",
            },
            "matched",
        )
    ],
}


def hook_commands(settings):
    return [
        hook["command"]
        for groups in settings["hooks"].values()
        for group in groups
        for hook in group["hooks"]
    ]


def uncovered_scripts(settings):
    """Return the hook scripts in the settings that have no known-bad case."""

    return sorted({Path(command).name for command in hook_commands(settings)} - set(CASES))


def refuses(command, event, expected_text):
    completed = subprocess.run(
        [os.path.expandvars(command)],
        check=False,
        input=json.dumps(event),
        capture_output=True,
        text=True,
        timeout=30,
    )

    return expected_text in completed.stdout


def main():
    settings = json.loads(SETTINGS.read_text())
    failures = [f"{script} has no preflight case" for script in uncovered_scripts(settings)]

    if not hook_commands(settings):
        failures.append("settings.json holds no hooks, so the bot would run unguarded")

    for command in sorted(set(hook_commands(settings))):
        for event, expected_text in CASES.get(Path(command).name, []):
            try:
                caught = refuses(command, event, expected_text)
            except (OSError, subprocess.TimeoutExpired) as error:
                failures.append(f"{command} could not run: {error}")
                continue

            if not caught:
                failures.append(f"{command} let through {json.dumps(event)[:100]}")

    for failure in failures:
        print(f"::error::{failure}")

    print(
        "Every bug bot hook refused its known-bad input."
        if not failures
        else "Bug bot hooks failed preflight."
    )

    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
