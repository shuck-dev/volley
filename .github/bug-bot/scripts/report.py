#!/usr/bin/env python3
"""Show a dry run's diagnosis in the job summary, since a dry run posts nothing to Linear or GitHub."""

import json
import os
import sys
from pathlib import Path


def diagnosis_body(run):
    output = run["structured_output"]

    if output is None:
        return f"Ran out of budget before a final answer ({run['subtype']}). Last notes:\n\n{run['partial_text']}"

    verdict = "A headless test can reproduce it." if output["headless_reproducible"] else "No headless test can reproduce it."

    return (
        f"Root cause: `{output['location']}`\n\n{output['summary']}\n\n"
        f"Reproduction: {output['reproduction']}\n\n{verdict}"
    )


def main():
    pick = json.loads(Path(os.environ["PICK_FILE"]).read_text())
    run = json.loads(Path(os.environ["RUN_FILE"]).read_text())

    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
        summary.write(f"## Dry run: {pick['title']}\n\n{diagnosis_body(run)}\n\nBillable tokens: {run['billable_tokens']}, first turn: {run['first_turn_usage']}\n")

    return 0


if __name__ == "__main__":
    sys.exit(main())
