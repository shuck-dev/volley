#!/usr/bin/env python3
"""Show a dry run's diagnosis in the job summary, since a dry run posts nothing to Linear or GitHub."""

import json
import os
import sys
from pathlib import Path

from run_stage import CAP_SUBTYPES


def diagnosis_body(run):
    output = run["structured_output"]

    if output is None:
        if run["subtype"] in CAP_SUBTYPES:
            reason = f"Stopped at its turn or budget cap ({run['subtype']}) before a final answer."
        else:
            reason = f"Finished ({run['subtype']}) without a structured answer."

        return f"{reason} Last notes:\n\n{run['partial_text']}"

    verdict = "A headless test can reproduce it." if output["headless_reproducible"] else "No headless test can reproduce it."

    return (
        f"Root cause: `{output['location']}`\n\n{output['summary']}\n\n"
        f"Reproduction: {output['reproduction']}\n\n{verdict}"
    )


def usage_line(usage):
    """Return input, cache and output tokens as one readable line."""

    return (
        f"{usage.get('input_tokens', 0)} input, {usage.get('cache_creation_input_tokens', 0)} cache written, "
        f"{usage.get('cache_read_input_tokens', 0)} cache read, {usage.get('output_tokens', 0)} output tokens"
    )


def main():
    pick = json.loads(Path(os.environ["PICK_FILE"]).read_text())
    run = json.loads(Path(os.environ["RUN_FILE"]).read_text())

    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
        summary.write(f"## Dry run: {pick['title']}\n\n{diagnosis_body(run)}\n\nBillable tokens: {run['billable_tokens']}. First turn: {usage_line(run['first_turn_usage'])}.\n")

    return 0


if __name__ == "__main__":
    sys.exit(main())
