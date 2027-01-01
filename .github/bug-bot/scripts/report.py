#!/usr/bin/env python3
"""Show the diagnosis in the job summary and, on a real run,
write it to Linear as a document on the issue."""

import json
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts" / "clients"))
sys.path.insert(0, str(Path(__file__).resolve().parent / "fixing"))
sys.path.insert(0, str(Path(__file__).resolve().parent / "claiming"))

import selection
from attempts import all_attempts_text, read_attempts, was_cut_short
from broken_runs import clear_broken_runs, record_broken_run
from call_linear import post_graphql
from claims import clear_claims
from hand_off import is_handed_off
from issue_state import create_document, move_issue, read_issue
from run_record import bot_tried, fenced
from secret_check import CANARY, holds_secret
from stages import CAP_SUBTYPES

WITHHELD_NOTE = (
    "The model or issue text held something that looks like a secret, so it was withheld."
)
# The closes kind moves the bug along with its pull request, to Completed when that merges.
LINK_MUTATION = """
mutation($issueId: String!, $url: String!) {
  attachmentLinkGitHubPR(issueId: $issueId, url: $url, linkKind: closes) { success }
}
"""


def reproduction_verdict(output):
    return (
        "A headless test can reproduce it."
        if output["headless_reproducible"]
        else "No headless test can reproduce it."
    )


def diagnosis_body(run):
    output = run["structured_output"]

    if output is None:
        if run["subtype"] in CAP_SUBTYPES:
            reason = (
                f"Stopped at its turn, budget or time cap ({run['subtype']}) before a final answer."
            )
        else:
            reason = f"Finished ({run['subtype']}) without a structured answer."

        return f"{reason} Last notes:\n\n{fenced(run['partial_text'])}"

    verdict = reproduction_verdict(output)

    return (
        f"Root cause location:\n\n{fenced(output['location'])}\n"
        f"\nSummary:\n\n{fenced(output['summary'])}\n\n"
        f"Reproduction:\n\n{fenced(output['reproduction'])}\n\n{verdict}"
    )


def usage_line(usage):
    return (
        f"{usage.get('input_tokens', 0)} input, "
        f"{usage.get('cache_creation_input_tokens', 0)} cache written, "
        f"{usage.get('cache_read_input_tokens', 0)} cache "
        f"read, {usage.get('output_tokens', 0)} output tokens"
    )


def heading(dry_run):
    return "## Dry run" if dry_run else "## Run"


def is_withheld(pick, run):
    """Return whether the title or the model's text holds a secret, here or already in the stage."""

    published = json.dumps([pick["title"], run["structured_output"], run["partial_text"]])

    return run["withheld"] or holds_secret(published, CANARY)


def summary_text(pick, run, dry_run):
    usage = (
        f"Billable tokens: {run['billable_tokens']}. First "
        f"turn: {usage_line(run['first_turn_usage'])}."
    )

    if is_withheld(pick, run):
        return f"{heading(dry_run)}\n\n{WITHHELD_NOTE}\n\n{usage}\n"

    return (
        f"{heading(dry_run)}\n\nIssue title:\n\n"
        f"{fenced(pick['title'])}\n\n{diagnosis_body(run)}\n\n{usage}\n"
    )


def fix_was_cut_short(run, attempts, is_second_owed):
    """Return whether a bug handed to the fix stage lacks an attempt it was owed,
    or its last one says nothing about it."""

    if not is_handed_off(run):
        return False

    owed = "second" if is_second_owed else "first"

    return owed not in attempts or was_cut_short(attempts[owed])


def document_title(pick, run):
    if is_withheld(pick, run):
        subject, outcome = pick["identifier"], "no diagnosis"
    else:
        subject = pick["title"]
        outcome = "root cause" if run["structured_output"] else "no diagnosis"

    return f"{subject}: {outcome} {selection.BOT_DOCUMENT_SUFFIX}"


def document_body(pick, run, run_url, attempts):
    """Return the document's text, ending with the attempts at a fix when there were any."""

    shown = WITHHELD_NOTE if is_withheld(pick, run) else diagnosis_body(run)
    retry = "Delete this document to have the bot try the bug again."
    body = f"{shown}\n\nStop reason: {run['subtype']}.\n\n[Bug bot run]({run_url})\n\n{retry}\n"

    if not attempts:
        return body

    return f"{body}\n{WITHHELD_NOTE if holds_secret(attempts, CANARY) else attempts}\n"


def write_document(api_key, pick, run, run_url, attempts):
    content = document_body(pick, run, run_url, attempts)
    create_document(api_key, pick["id"], document_title(pick, run), content)


def link_pull_request(api_key, pick, address):
    data = post_graphql(api_key, LINK_MUTATION, {"issueId": pick["id"], "url": address})

    if data["attachmentLinkGitHubPR"]["success"] is not True:
        raise RuntimeError("Linear reported success false for the pull request link")


def settle_claim(pick, summary):
    """Remove the bot's claim once the bug is where it
    belongs. The next run removes one that stays behind."""

    try:
        clear_claims(os.environ["LINEAR_API_KEY"], pick["id"])
    except RuntimeError as error:
        print(f"The claim on {pick['identifier']} stays until the next run: {error}")
        summary.write(
            f"\nThe claim on {pick['identifier']} could "
            "not be removed, so the next run removes it.\n"
        )


def release_bug(pick, summary, reason):
    """Return a bug a real run claimed to the state it came from.

    A person's change wins: the bug stays put unless it is still Dispatched and unassigned.
    Return False when a person's change left it put."""

    api_key = os.environ["LINEAR_API_KEY"]

    try:
        state_id, assignee_id = read_issue(api_key, pick["id"])

        if state_id != selection.DISPATCHED_STATE_ID or assignee_id is not None:
            summary.write(
                f"\n{reason} {pick['identifier']} was changed by a "
                "person since the claim, so it was left as it is.\n"
            )
            settle_claim(pick, summary)

            return False

        move_issue(api_key, pick["id"], pick["prior_state_id"])
    except Exception:
        summary.write(
            f"\nCould not return {pick['identifier']} to its prior state. "
            "It stays in Dispatched until the next run returns it.\n"
        )
        raise

    summary.write(f"\n{reason} {pick['identifier']} went back to its prior state.\n")
    settle_claim(pick, summary)

    return True


def release_broken_run(pick, summary, reason):
    """Return a bug whose run broke before finishing with it, and count the run against it.

    A bug a person has taken is not counted, nor is a run ended by both accounts' usage limit."""

    if not release_bug(pick, summary, reason):
        return

    if Path(os.environ["LIMIT_SPENT_FILE"]).exists():
        summary.write(
            "\nBoth accounts spent their usage limit, so the run does not count against the bug.\n"
        )

        return

    outcome = record_broken_run(
        os.environ["LINEAR_API_KEY"], pick["id"], pick["identifier"], os.environ["RUN_URL"]
    )
    summary.write(f"\n{outcome}\n")


def main():
    dry_run = os.environ["DRY_RUN"] == "true"
    run_file = Path(os.environ["RUN_FILE"])
    pick_file = Path(os.environ["PICK_FILE"])
    stage_failed = os.environ["STAGE_RESULT"] != "success"

    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
        missing = [file.name for file in (pick_file, run_file) if not file.exists()]

        if missing:
            summary.write(
                f"{heading(dry_run)}\n\nThe stage produced no run record, "
                f"so there is no diagnosis. Missing: {', '.join(missing)}.\n"
            )

            if dry_run:
                return 0

            if pick_file.exists():
                release_broken_run(
                    json.loads(pick_file.read_text()), summary, "The stage produced no run record."
                )

            return 1

        pick = json.loads(pick_file.read_text())
        run = json.loads(run_file.read_text())
        summary.write(summary_text(pick, run, dry_run))

        withheld = is_withheld(pick, run)

        if dry_run:
            summary.write("\nDry run: no Linear document was written.\n")

            return 1 if withheld else 0

        attempts = read_attempts(Path(os.environ["ATTEMPTS_DIR"]))
        pull_request = os.environ["PULL_REQUEST"]
        is_second_owed = os.environ["SECOND_OWED"] == "true"
        open_broke = os.environ["OPEN_RESULT"] not in ("success", "skipped")
        cut_short = open_broke or fix_was_cut_short(run, attempts, is_second_owed)

        if not bot_tried(run) or (not pull_request and cut_short):
            release_broken_run(
                pick,
                summary,
                "The run broke before it finished with the bug, so no document was written.",
            )

            return 1

        try:
            write_document(
                os.environ["LINEAR_API_KEY"],
                pick,
                run,
                os.environ["RUN_URL"],
                all_attempts_text(attempts),
            )
        except Exception:
            summary.write("\nLinear document write failed.\n")
            release_broken_run(pick, summary, "The document write failed.")
            raise

        summary.write("\nLinear document written.\n")
        clear_broken_runs(os.environ["LINEAR_API_KEY"], pick["id"], pick["identifier"])

        if pull_request:
            link_pull_request(os.environ["LINEAR_API_KEY"], pick, pull_request)
            summary.write(
                f"\nLinked {pull_request}, so {pick['identifier']} stays in Dispatched.\n"
            )
            settle_claim(pick, summary)
        else:
            release_bug(pick, summary, "The run is over.")

    return 1 if stage_failed or withheld else 0


if __name__ == "__main__":
    sys.exit(main())
