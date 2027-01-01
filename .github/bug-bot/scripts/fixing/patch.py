#!/usr/bin/env python3
"""Turn the fix stage's edits to the game's folders
into a patch file, and show both in the job summary.
Usage: patch.py <fix folder>, run from the edited checkout.
It adds fix.patch or verdict.txt beside run.json."""

import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from attempts import (
    PATCH_FILE,
    PATCH_LIMIT,
    RUN_FILE,
    VERDICT_FILE,
    fix_summary,
    is_fixed,
    is_worth_another_attempt,
)
from run_record import bot_tried, fenced
from secret_check import CANARY, holds_secret
from stages import EDITABLE_FOLDERS, PROOF_TEST, PROTECTED_FOLDERS, TEST_FOLDER
from workspace_edits import collect_edits, is_game_file

SECRET_REASON = "it holds something that looks like a secret"
LFS_POINTER = "version https://git-lfs.github.com/spec/"


def is_inside(path, folders):
    return any(path.startswith(f"{folder}/") for folder in folders)


def is_editable(path):
    """Return whether the fix may change this path. Any other
    type of file could hold settings that a tool obeys."""

    return (
        is_game_file(path)
        and is_inside(path, EDITABLE_FOLDERS)
        and not is_inside(path, PROTECTED_FOLDERS)
    )


def is_test(path):
    return path.startswith(f"{TEST_FOLDER}/")


def refusal_reasons(paths, patch_text):
    """Return why the patch may not be used, one phrase for each rule it breaks."""

    # The repr keeps a line break in a file name from starting a workflow command.
    outside = [repr(path) for path in sorted(paths) if not is_editable(path)]
    rules = (
        (
            bool(outside),
            (
                "it changes files that are not the game's own, or "
                f"outside the editable folders ({', '.join(outside)})"
            ),
        ),
        (PROOF_TEST not in paths, "it holds no proof test"),
        (all(is_test(path) for path in paths), "it changes no game file"),
        (
            "GIT binary patch" in patch_text.splitlines(),
            "it holds a binary file, which nobody can read here",
        ),
        # The bot's push uploads nothing to Git LFS, so a pointer to a new file would lead nowhere.
        (LFS_POINTER in patch_text, "it holds a file that Git LFS stores"),
        (holds_secret(patch_text, CANARY), SECRET_REASON),
    )

    return [reason for broken, reason in rules if broken]


def git(*arguments):
    return subprocess.run(["git", *arguments], check=True, capture_output=True, text=True).stdout


def split_paths(listing):
    return [path for path in listing.split("\0") if path]


def write_patch(patch_file, summary):
    """Write the patch when it breaks no rule, and return the reasons it was refused."""

    with tempfile.TemporaryDirectory() as folder:
        paths, patch_text, not_game = collect_edits(Path.cwd(), Path(folder) / "edited")

    reasons = refusal_reasons([*paths, *not_game], patch_text)

    if not reasons:
        patch_file.write_text(patch_text)
        summary.write(f"\nPatch:\n\n{fenced(patch_text, PATCH_LIMIT)}\n")

    return reasons


def no_patch_verdict(run, reasons):
    """Return why an attempt left no patch, for the next attempt and the report."""

    if reasons:
        return f"The patch was refused: {', and '.join(reasons)}."

    if run is None:
        return "The fix stage left no run record."

    if run["structured_output"] is None:
        return f"The fix stage stopped ({run['subtype']}) before it gave an answer."

    return "The fix stage gave up."


def needs_a_person(run, reasons):
    """Return whether a secret or an outage ended the attempt,
    which fails the job and earns no other attempt."""

    return SECRET_REASON in reasons or (run is not None and (run["withheld"] or not bot_tried(run)))


def main():
    folder = Path(sys.argv[1])
    run_file = folder / RUN_FILE
    run = json.loads(run_file.read_text()) if run_file.exists() else None
    fixed = run is not None and is_fixed(run)

    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
        summary.write(f"## Fix\n\n{fix_summary(run)}\n")
        reasons = write_patch(folder / PATCH_FILE, summary) if fixed else []
        patched = fixed and not reasons

        if not patched:
            verdict = no_patch_verdict(run, reasons)
            (folder / VERDICT_FILE).write_text(f"{verdict}\n")
            print(verdict)
            summary.write(f"\n{fenced(verdict)}\n")

    broken = needs_a_person(run, reasons)
    retry = not patched and not broken and is_worth_another_attempt(run)

    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write(f"patched={str(patched).lower()}\nretry={str(retry).lower()}\n")

    return 1 if broken else 0


if __name__ == "__main__":
    sys.exit(main())
