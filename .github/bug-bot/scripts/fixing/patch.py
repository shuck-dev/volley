#!/usr/bin/env python3
"""Turn the fix stage's edits to the game's folders into a patch file, and show both in the job summary.
Usage: patch.py <fix run.json> <patch file>, run from the edited checkout."""

import json
import os
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from report import fenced
from secret_check import CANARY, holds_secret
from stages import EDITABLE_FOLDERS, PROTECTED_FOLDERS, TEST_FOLDER

PATCH_LIMIT = 20000


def is_inside(path, folders):
    return any(path.startswith(f"{folder}/") for folder in folders)


def is_editable(path):
    """Return whether the fix may change this path. A dotfile could change how git shows the patch."""

    hidden = any(part.startswith(".") for part in path.split("/"))

    return is_inside(path, EDITABLE_FOLDERS) and not is_inside(path, PROTECTED_FOLDERS) and not hidden


def is_test(path):
    return path.startswith(f"{TEST_FOLDER}/")


def refusal_reasons(paths, patch_text):
    """Return why the patch may not be used, one phrase for each rule it breaks."""

    # The repr keeps a line break in a file name from starting a workflow command.
    outside = [repr(path) for path in sorted(paths) if not is_editable(path)]
    rules = (
        (bool(outside), f"it changes files outside the editable folders ({', '.join(outside)})"),
        (not any(is_test(path) for path in paths), "it changes no test"),
        (all(is_test(path) for path in paths), "it changes no game file"),
        ("GIT binary patch" in patch_text.splitlines(), "it holds a binary file, which nobody can read here"),
        (holds_secret(patch_text, CANARY), "it holds something that looks like a secret"),
    )

    return [reason for broken, reason in rules if broken]


def git(*arguments):
    return subprocess.run(["git", *arguments], check=True, capture_output=True, text=True).stdout


def split_paths(listing):
    return [path for path in listing.split("\0") if path]


def collect_edits():
    """Return the changed paths in the editable folders, their patch, and the changed paths left out of it.

    Claude Code leaves files of its own at the root of the checkout, so a path elsewhere is no reason to refuse."""

    git("add", "--all", "--", *EDITABLE_FOLDERS)
    names = git("diff", "--cached", "--name-only", "--no-renames", "-z")
    patch_text = git("diff", "--cached", "--binary", "--no-renames", "--no-ext-diff", "--no-textconv")
    left_out = git("ls-files", "--others", "--modified", "--exclude-standard", "-z")

    return split_paths(names), patch_text, split_paths(left_out)


def is_fixed(run):
    output = run["structured_output"]

    return output is not None and output["outcome"] == "fixed"


def fix_summary(run):
    """Return what the fix stage said, or its last notes when it stopped without an answer."""

    output = run["structured_output"]
    tokens = f"Billable tokens: {run['billable_tokens']}."

    if run["withheld"]:
        return f"The fix stage's text held something that looks like a secret, so it was withheld.\n\n{tokens}"

    if output is None:
        return f"No fix ({run['subtype']}). Last notes:\n\n{fenced(run['partial_text'])}\n\n{tokens}"

    if not is_fixed(run):
        return f"The fix stage gave up:\n\n{fenced(output['summary'])}\n\n{tokens}"

    return f"Summary:\n\n{fenced(output['summary'])}\n\nExpected failure:\n\n{fenced(output['expected_failure'])}\n\n{tokens}"


def write_patch(patch_file, summary):
    """Write the patch when it breaks no rule, and return whether it did."""

    paths, patch_text, left_out = collect_edits()
    reasons = refusal_reasons(paths, patch_text)

    if left_out:
        summary.write(f"\nChanged but left out of the patch:\n\n{fenced(', '.join(map(repr, left_out)))}\n")

    if reasons:
        message = f"The patch was refused: {', and '.join(reasons)}."
        print(f"::error::{message}")
        summary.write(f"\n{fenced(message)}\n")

        return False

    patch_file.write_text(patch_text)
    summary.write(f"\nPatch:\n\n{fenced(patch_text, PATCH_LIMIT)}\n")

    return True


def main():
    run_file = Path(sys.argv[1])
    run = json.loads(run_file.read_text()) if run_file.exists() else None
    fixed = run is not None and is_fixed(run)
    patched = False

    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
        summary.write(f"## Fix\n\n{fix_summary(run) if run else 'The fix stage left no run record.'}\n")

        if fixed:
            patched = write_patch(Path(sys.argv[2]), summary)

    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write(f"patched={str(patched).lower()}\n")

    return 1 if fixed and not patched else 0


if __name__ == "__main__":
    sys.exit(main())
