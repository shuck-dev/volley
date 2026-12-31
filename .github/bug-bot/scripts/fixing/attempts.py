"""Judge and describe the bot's attempts at a fix, from the records the fix and prove jobs leave.
A folder of attempts holds the artifacts fix-<name> and proof-<name>, each in a folder of its own."""

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from run_record import fenced

ATTEMPT_NAMES = ("first", "second")
RUN_FILE = "run.json"
PATCH_FILE = "fix.patch"
VERDICT_FILE = "verdict.txt"
PATCH_LIMIT = 20000


def is_fixed(run):
    output = run["structured_output"]

    return output is not None and output["outcome"] == "fixed"


def is_worth_another_attempt(run):
    """Return whether a fresh attempt could do better than one with no usable patch, unless it gave up for a reason."""

    return run is None or run["structured_output"] is None or is_fixed(run)


def fix_summary(run):
    """Return what the fix stage said, or its last notes when it stopped without an answer."""

    if run is None:
        return "The fix stage left no run record."

    output = run["structured_output"]
    tokens = f"Billable tokens: {run['billable_tokens']}."

    if run["withheld"]:
        return f"The fix stage's text held something that looks like a secret, so it was withheld.\n\n{tokens}"

    if output is None:
        return f"No fix ({run['subtype']}). Last notes:\n\n{fenced(run['partial_text'])}\n\n{tokens}"

    if not is_fixed(run):
        return f"The fix stage gave up:\n\n{fenced(output['summary'])}\n\n{tokens}"

    return f"Summary:\n\n{fenced(output['summary'])}\n\nExpected failure:\n\n{fenced(output['expected_failure'])}\n\n{tokens}"


def read_optional(path):
    # The verdict is cut to a byte length, which can split a character.
    return path.read_text(errors="replace") if path.exists() else ""


def read_attempt(folder, name):
    """Return an attempt's run, patch and verdict, or None when the attempt left nothing."""

    fix = folder / f"fix-{name}"

    if not fix.is_dir():
        return None

    run_text = read_optional(fix / RUN_FILE)

    return {
        "run": json.loads(run_text) if run_text else None,
        "patch": read_optional(fix / PATCH_FILE),
        # The prove job's verdict follows a patch, and the fix job's says why there is none.
        "verdict": read_optional(folder / f"proof-{name}" / VERDICT_FILE) or read_optional(fix / VERDICT_FILE),
    }


def attempt_text(name, attempt):
    parts = [f"## {name.capitalize()} fix attempt", fix_summary(attempt["run"])]

    if attempt["patch"]:
        parts.append(f"Patch:\n\n{fenced(attempt['patch'], PATCH_LIMIT)}")

    if attempt["verdict"]:
        parts.append(f"Result:\n\n{fenced(attempt['verdict'])}")

    return "\n\n".join(parts)


def all_attempts_text(folder):
    """Return every attempt in the folder as one text, empty when the bug never reached the fix stage."""

    attempts = [(name, read_attempt(folder, name)) for name in ATTEMPT_NAMES]

    return "\n\n".join(attempt_text(name, attempt) for name, attempt in attempts if attempt)
