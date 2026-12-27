#!/usr/bin/env python3
"""Turn the fix stage's edits into a patch file and show both in the job summary, refusing edits outside the game's folders.
Usage: patch.py <fix run.json> <patch file>, run from the edited checkout."""

import json
import os
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from report import fenced
from secret_check import CANARY, holds_secret
from stages import EDITABLE_FOLDERS, TEST_FOLDER

PATCH_LIMIT = 20000


def is_editable(path):
    return any(path.startswith(f"{folder}/") for folder in EDITABLE_FOLDERS)


def is_test(path):
    return path.startswith(f"{TEST_FOLDER}/")


def refusal_reasons(paths, patch_text):
    """Return why the patch may not be replayed, one phrase for each rule it breaks."""

    outside = sorted(path for path in paths if not is_editable(path))
    rules = (
        (bool(outside), f"it changes files outside the editable folders ({', '.join(outside)})"),
        (not any(is_test(path) for path in paths), "it changes no test"),
        (all(is_test(path) for path in paths), "it changes no game file"),
        (holds_secret(patch_text, CANARY), "it holds something that looks like a secret"),
    )

    return [reason for broken, reason in rules if broken]


def git(*arguments):
    return subprocess.run(["git", *arguments], check=True, capture_output=True, text=True).stdout


def collect_edits():
    """Stage every edit and return the changed paths and the patch."""

    git("add", "--all")
    names = git("diff", "--cached", "--name-only", "--no-renames", "-z")
    patch_text = git("diff", "--cached", "--binary", "--no-renames", "--no-ext-diff", "--no-textconv")

    return [path for path in names.split("\0") if path], patch_text


def fix_summary(run):
    """Return what the fix stage said, or its last notes when it stopped without an answer."""

    output = run["structured_output"]

    if output is None:
        return f"No fix ({run['subtype']}). Last notes:\n\n{fenced(run['partial_text'])}"

    if output["outcome"] != "fixed":
        return f"The fix stage gave up:\n\n{fenced(output['summary'])}"

    return f"Summary:\n\n{fenced(output['summary'])}\n\nExpected failure:\n\n{fenced(output['expected_failure'])}"


def main():
    run = json.loads(Path(sys.argv[1]).read_text())
    output = run["structured_output"]
    fixed = output is not None and output["outcome"] == "fixed"
    reasons = []

    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
        summary.write(f"## Fix\n\n{fix_summary(run)}\n\nBillable tokens: {run['billable_tokens']}.\n")

        if fixed:
            paths, patch_text = collect_edits()
            reasons = refusal_reasons(paths, patch_text)

            if reasons:
                message = f"The patch was refused: {', and '.join(reasons)}."
                print(f"::error::{message}")
                summary.write(f"\n{message}\n")
            else:
                Path(sys.argv[2]).write_text(patch_text)
                summary.write(f"\nPatch:\n\n{fenced(patch_text, PATCH_LIMIT)}\n")

    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write(f"patched={str(fixed and not reasons).lower()}\n")

    return 1 if reasons else 0


if __name__ == "__main__":
    sys.exit(main())
