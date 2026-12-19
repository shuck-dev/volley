#!/usr/bin/env python3
"""Show a dry run's diagnosis in the job summary, since a dry run posts nothing to Linear or GitHub."""

import json
import os
import re
import sys
from pathlib import Path

from stages import CAP_SUBTYPES

TEXT_LIMIT = 2000


def fenced(text):
    """Put model or issue text in a code fence, capped, so nothing in it renders as a link or image."""

    shown = text if len(text) <= TEXT_LIMIT else text[:TEXT_LIMIT] + " [cut]"
    longest_run = max((len(run) for run in re.findall(r"`+", shown)), default=0)
    fence = "`" * max(3, longest_run + 1)

    return f"{fence}text\n{shown}\n{fence}"


def reproduction_verdict(output):
    return "A headless test can reproduce it." if output["headless_reproducible"] else "No headless test can reproduce it."


def diagnosis_body(run):
    output = run["structured_output"]

    if output is None:
        if run["subtype"] in CAP_SUBTYPES:
            reason = f"Stopped at its turn or budget cap ({run['subtype']}) before a final answer."
        else:
            reason = f"Finished ({run['subtype']}) without a structured answer."

        return f"{reason} Last notes:\n\n{fenced(run['partial_text'])}"

    verdict = reproduction_verdict(output)

    return (
        f"Root cause location:\n\n{fenced(output['location'])}\n\nSummary:\n\n{fenced(output['summary'])}\n\n"
        f"Reproduction:\n\n{fenced(output['reproduction'])}\n\n{verdict}"
    )


def usage_line(usage):
    return (
        f"{usage.get('input_tokens', 0)} input, {usage.get('cache_creation_input_tokens', 0)} cache written, "
        f"{usage.get('cache_read_input_tokens', 0)} cache read, {usage.get('output_tokens', 0)} output tokens"
    )


def summary_text(pick, run):
    usage = f"Billable tokens: {run['billable_tokens']}. First turn: {usage_line(run['first_turn_usage'])}."

    return f"## Dry run\n\nIssue title:\n\n{fenced(pick['title'])}\n\n{diagnosis_body(run)}\n\n{usage}\n"


def main():
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
        run_file = Path(os.environ["RUN_FILE"])
        pick_file = Path(os.environ["PICK_FILE"])

        if not run_file.exists() or not pick_file.exists():
            summary.write("## Dry run\n\nThe stage produced no run record, so there is no diagnosis.\n")

            return 0

        summary.write(summary_text(json.loads(pick_file.read_text()), json.loads(run_file.read_text())))

    return 0


if __name__ == "__main__":
    sys.exit(main())
