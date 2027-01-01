#!/usr/bin/env python3
"""Hold a patch to the repository's own commit checks,
by running lefthook over it in a clean checkout.
Usage: code_rules.py <patch file> <proof file>,
run from that checkout. It adds any broken rule to the proof file."""

import os
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from secret_check import clean_environment
from stages import PROOF_TEST
from workspace_edits import run

# These start Godot on the patch's code, which only the sealed container may do.
RUNS_THE_CODE = ("gut", "script-warnings")
# Ruff and shellcheck obey settings beside the files they read.
# A hostile one could name any file on the machine.
OBEYS_SETTINGS = ("ruff", "ruff-format", "shellcheck")
# These check files no fix can change, or need a tool this job does not install.
NOT_NEEDED = ("ci-tests", "gitleaks", "pip-audit")
# Without this, lefthook stops at the first broken rule.
LOCAL_SETTINGS = "pre-commit:\n  piped: false\n"
# Lefthook's own lines, around what the checks print.
NOISE = re.compile(r"exit status \d+|│.*|^summary:.*|^\s*[✓✗─].*")
RULES_LIMIT = 2000


def readable(output):
    """Return what the checks printed, without lefthook's own lines."""

    lines = (NOISE.sub("", line).rstrip() for line in output.splitlines())

    return "\n".join(line for line in lines if line)[:RULES_LIMIT]


def broken_rules(checkout, patch_file):
    """Apply the patch without its proof test,
    and return the rules it breaks, empty when it breaks none.

    Lefthook formats the checkout's copy as it goes, so formatting is never one of them."""

    run("git", "apply", "--index", f"--exclude={PROOF_TEST}", str(patch_file), folder=checkout)
    (checkout / "lefthook-local.yml").write_text(LOCAL_SETTINGS)
    completed = subprocess.run(
        ["lefthook", "run", "pre-commit", "--no-auto-install"],
        check=False,
        stdin=subprocess.DEVNULL,
        capture_output=True,
        text=True,
        cwd=checkout,
        env=clean_environment(
            LEFTHOOK_EXCLUDE=",".join(RUNS_THE_CODE + OBEYS_SETTINGS + NOT_NEEDED), NO_COLOR="1"
        ),
    )

    if completed.returncode == 0:
        return ""

    return readable(completed.stdout + completed.stderr) or "a check failed and printed nothing"


def main():
    patch_file, proof_file = (Path(argument).resolve() for argument in sys.argv[1:3])
    rules = broken_rules(Path.cwd(), patch_file)

    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write(f"clean={str(not rules).lower()}\n")

    if rules:
        with open(proof_file, "a") as proof:
            proof.write(f"\nThe fix breaks these code rules.\n\n{rules}\n")

        with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
            indented = "\n".join(f"    {line}" for line in rules.splitlines())
            summary.write(f"\n## Broken code rules\n\n{indented}\n")

    print("The fix breaks code rules." if rules else "The fix breaks no code rule.")

    return 0


if __name__ == "__main__":
    sys.exit(main())
