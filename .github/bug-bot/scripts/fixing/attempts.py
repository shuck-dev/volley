"""Judge and describe the bot's attempts at a fix, from the files the fix and prove jobs leave.
A folder of attempts holds a folder for each,
named after it, with the files of both jobs side by side."""

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from run_record import bot_tried, fenced

ATTEMPT_NAMES = ("first", "second")
RUN_FILE = "run.json"
PATCH_FILE = "fix.patch"
# The fix job writes the verdict when it has no patch, and the prove job the proof when it has one.
VERDICT_FILE = "verdict.txt"
PROOF_FILE = "proof.txt"
PATCH_LIMIT = 20000


def is_fixed(run):
    output = run["structured_output"]

    return output is not None and output["outcome"] == "fixed"


def is_worth_another_attempt(run):
    """Return whether a fresh attempt could do better than one
    with no usable patch, unless it gave up for a reason."""

    return run is None or run["structured_output"] is None or is_fixed(run)


def fix_summary(run):
    """Return what the fix stage said, or its last notes when it stopped without an answer."""

    if run is None:
        return "The fix stage left no run record."

    output = run["structured_output"]
    tokens = f"Billable tokens: {run['billable_tokens']}."

    if run["withheld"]:
        return (
            "The fix stage's text held something that looks "
            f"like a secret, so it was withheld.\n\n{tokens}"
        )

    if output is None:
        return (
            f"No fix ({run['subtype']}). Last notes:\n\n{fenced(run['partial_text'])}\n\n{tokens}"
        )

    if not is_fixed(run):
        return f"The fix stage gave up:\n\n{fenced(output['summary'])}\n\n{tokens}"

    return (
        f"Summary:\n\n{fenced(output['summary'])}\n\nExpected failure:\n"
        f"\n{fenced(output['expected_failure'])}\n\n{tokens}"
    )


def read_optional(path):
    # The verdict is cut to a byte length, which can split a character.
    return path.read_text(errors="replace") if path.exists() else ""


def read_attempt(folder, name):
    """Return an attempt's run, patch and verdict, or None when the attempt left nothing."""

    attempt = folder / name

    if not attempt.is_dir() or not any(attempt.iterdir()):
        return None

    run_text = read_optional(attempt / RUN_FILE)

    return {
        "run": json.loads(run_text) if run_text else None,
        "patch": read_optional(attempt / PATCH_FILE),
        "verdict": read_optional(attempt / PROOF_FILE) or read_optional(attempt / VERDICT_FILE),
    }


def read_attempts(folder):
    """Return the attempts that left something, by name in the order they ran."""

    attempts = {name: read_attempt(folder, name) for name in ATTEMPT_NAMES}

    return {name: attempt for name, attempt in attempts.items() if attempt}


def was_cut_short(attempt):
    """Return whether an attempt ended on a fault of its job or an outage,
    and so says nothing about the bug."""

    run = attempt["run"]

    return run is None or not bot_tried(run) or not attempt["verdict"]


def attempt_text(name, attempt):
    parts = [f"## {name.capitalize()} fix attempt", fix_summary(attempt["run"])]

    if attempt["patch"]:
        parts.append(f"Patch:\n\n{fenced(attempt['patch'], PATCH_LIMIT)}")

    if attempt["verdict"]:
        parts.append(f"Result:\n\n{fenced(attempt['verdict'])}")

    return "\n\n".join(parts)


def all_attempts_text(attempts):
    """Return every attempt as one text, empty when the bug never reached the fix stage."""

    return "\n\n".join(attempt_text(name, attempt) for name, attempt in attempts.items())
