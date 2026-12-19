#!/usr/bin/env python3
"""Write a bug bot run back to Linear: the diagnosis comment and the ledger line, or release the claim.

A run that failed before the agent started gives the bug back, and it does not count toward the night. Reads its settings from the environment, as bug-bot.yml sets them.
"""

import json
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import selection
from raise_carnivals import post_graphql

COMMENT_MUTATION = """
mutation($issueId: String!, $body: String!) { commentCreate(input: { issueId: $issueId, body: $body }) { success } }
"""

REMOVE_LABEL_MUTATION = """
mutation($id: String!, $labelId: String!) { issueRemoveLabel(id: $id, labelId: $labelId) { success } }
"""

DELETE_COMMENT_MUTATION = """
mutation($id: String!) { commentDelete(id: $id) { success } }
"""


def diagnosis_body(run):
    output = run["structured_output"]

    if output is None:
        return f"Bug bot ran out of budget before a final answer ({run['subtype']}). Last notes:\n\n{run['partial_text']}"

    verdict = "A headless test can reproduce it." if output["headless_reproducible"] else "No headless test can reproduce it."

    return (
        f"Bug bot root cause: `{output['file']}:{output['line']}`\n\n{output['summary']}\n\n"
        f"Reproduction: {output['reproduction']}\n\n{verdict}"
    )


def release_claim(api_key, pick):
    post_graphql(api_key, REMOVE_LABEL_MUTATION, {"id": pick["id"], "labelId": pick["claim_label_id"]})
    post_graphql(api_key, DELETE_COMMENT_MUTATION, {"id": pick["claim_comment_id"]})
    print(f"Released {pick['identifier']}: the agent never started.")


def post_result(api_key, pick, run):
    body = f"{diagnosis_body(run)}\n\n{selection.ledger_line(pick['night'], run['billable_tokens'], os.environ['RUN_URL'])}"
    post_graphql(api_key, COMMENT_MUTATION, {"issueId": pick["id"], "body": body})
    print(f"Commented on {pick['identifier']}.")


def write_summary(pick, run):
    """Show a dry run's diagnosis in the job summary, as a dry run posts nothing to Linear."""

    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
        summary.write(f"## Dry run: {pick['title']}\n\n{diagnosis_body(run)}\n\nBillable tokens: {run['billable_tokens']}\n")


def main():
    if "--summary" in sys.argv[1:]:
        write_summary(json.loads(Path(os.environ["PICK_FILE"]).read_text()), json.loads(Path(os.environ["RUN_FILE"]).read_text()))

        return 0

    api_key = os.environ["LINEAR_API_KEY"]
    pick = json.loads(Path(os.environ["PICK_FILE"]).read_text())
    run_file = Path(os.environ["RUN_FILE"])

    if not Path(os.environ["STARTED_FILE"]).exists():
        release_claim(api_key, pick)

        return 0

    if not run_file.exists():
        # The agent ran but left no usable result, so the bug stays claimed and the night keeps its count.
        print(f"::error::{pick['identifier']} was claimed and its agent left no result.")

        return 1

    post_result(api_key, pick, json.loads(run_file.read_text()))

    return 0


if __name__ == "__main__":
    sys.exit(main())
