#!/usr/bin/env python3
"""Pick the next bug for the overnight bug bot and write pick.json for the later jobs.
A real run claims the bug by moving it to Dispatched; a dry run changes nothing in Linear."""

import json
import os
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts" / "clients"))
sys.path.insert(0, str(Path(__file__).resolve().parent / "claiming"))

import selection
from call_linear import post_graphql
from claims import mark_claimed, return_stuck_bugs
from issue_state import move_issue

ISSUE_FIELDS = """
      id identifier title description priority createdAt
      state { id }
      assignee { id }
      labels { nodes { name parent { name } } }
      attachments { nodes { url } }
      documents(first: 1, filter: { title: { endsWith: $botDocumentSuffix } }) { nodes { id } }
"""

CANDIDATES_QUERY = (
    """
query($teamKey: String!, $stateIds: [ID!]!, $bugLabel: String!, $botDocumentSuffix: String!, \
$after: String) {
  issues(first: 100, after: $after, filter: {
    team: { key: { eq: $teamKey } },
    state: { id: { in: $stateIds } },
    labels: { some: { name: { eqIgnoreCase: $bugLabel } } }
  }) {
    pageInfo { hasNextPage endCursor }
    nodes {"""
    + ISSUE_FIELDS
    + """    }
  }
}
"""
)

# A named bug is fetched without the candidate filters, so each rule it fails can be reported.
NAMED_QUERY = (
    """
query($teamKey: String!, $number: Float!, $botDocumentSuffix: String!) {
  issues(first: 1, filter: { team: { key: { eq: $teamKey } }, number: { eq: $number } }) {
    nodes {"""
    + ISSUE_FIELDS
    + """    }
  }
}
"""
)

IDENTIFIER_SHAPE = re.compile(rf"{selection.TEAM_KEY}-([0-9]+)")


def candidate_page(api_key, after):
    """Fetch one page of candidate issues, starting after the given cursor."""

    data = post_graphql(
        api_key,
        CANDIDATES_QUERY,
        {
            "teamKey": selection.TEAM_KEY,
            "stateIds": list(selection.ELIGIBLE_STATE_IDS),
            "bugLabel": selection.BUG_LABEL,
            "botDocumentSuffix": selection.BOT_DOCUMENT_SUFFIX,
            "after": after,
        },
    )

    return data["issues"]


def find_candidates(api_key):
    nodes = []
    page = candidate_page(api_key, None)

    while True:
        nodes.extend(page["nodes"])

        if not page["pageInfo"]["hasNextPage"]:
            break

        page = candidate_page(api_key, page["pageInfo"]["endCursor"])

    return selection.order_candidates(nodes)


def find_named(api_key, identifier):
    """Return the issue with this identifier whether or
    not it is eligible, or None when there is none."""

    match = IDENTIFIER_SHAPE.fullmatch(identifier)

    if not match:
        return None

    variables = {
        "teamKey": selection.TEAM_KEY,
        "number": int(match[1]),
        "botDocumentSuffix": selection.BOT_DOCUMENT_SUFFIX,
    }
    nodes = post_graphql(api_key, NAMED_QUERY, variables)["issues"]["nodes"]

    return nodes[0] if nodes else None


def write_picked(picked):
    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write(f"picked={str(picked).lower()}\n")


def decline_to_pick(reason):
    message = f"No bug taken: {reason}"
    print(message)

    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
        summary.write(f"{message}\n")

    write_picked(False)


def choose_named(api_key, identifier):
    """Return the named issue, or None after saying why the bot may not take it."""

    issue = find_named(api_key, identifier)

    if issue is None:
        # The input is echoed only when it has an identifier's shape.
        named = identifier if IDENTIFIER_SHAPE.fullmatch(identifier) else "the `issue` input"
        decline_to_pick(f"{named} matches no {selection.TEAM_KEY} issue.")

        return None

    reasons = selection.refusal_reasons(issue)

    if reasons:
        decline_to_pick(f"{identifier} {', and '.join(reasons)}.")

        return None

    return issue


def choose_next(api_key):
    candidates = find_candidates(api_key)

    if not candidates:
        decline_to_pick("no eligible bug.")

        return None

    return candidates[0]


def count_open_bug_pull_requests():
    """Return how many open pull requests carry the bug label,
    counting no further than the limit."""

    listing = subprocess.run(
        [
            "gh",
            "pr",
            "list",
            "--state",
            "open",
            "--label",
            selection.BUG_LABEL,
            "--limit",
            str(selection.OPEN_PULL_REQUEST_LIMIT),
            "--json",
            "number",
        ],
        check=True,
        capture_output=True,
        text=True,
    )

    return len(json.loads(listing.stdout))


def choose(api_key, wanted_identifier):
    """Return the bug to take, or None after saying why there is none."""

    if count_open_bug_pull_requests() >= selection.OPEN_PULL_REQUEST_LIMIT:
        decline_to_pick(f"{selection.OPEN_PULL_REQUEST_LIMIT} bug pull requests are already open.")

        return None

    if wanted_identifier:
        return choose_named(api_key, wanted_identifier)

    return choose_next(api_key)


def main():
    dry_run = os.environ["DRY_RUN"] == "true"
    wanted_identifier = os.environ.get("ISSUE", "").strip().upper()

    if not dry_run:
        for identifier in return_stuck_bugs(os.environ["LINEAR_API_KEY"]):
            print(f"Returned {identifier}, which an earlier run left claimed.")

    issue = choose(os.environ["LINEAR_API_KEY"], wanted_identifier)

    if issue is None:
        # A person asked for a named bug, so refusing it fails the run.
        return 1 if wanted_identifier else 0

    if not dry_run:
        # The mark goes first, so a run that breaks between the two leaves nothing it cannot find.
        mark_claimed(os.environ["LINEAR_API_KEY"], issue, os.environ["RUN_URL"])
        move_issue(os.environ["LINEAR_API_KEY"], issue["id"], selection.DISPATCHED_STATE_ID)

    pick = {key: issue[key] for key in ("id", "identifier", "title")}
    pick["description"] = issue["description"] or ""
    pick["prior_state_id"] = issue["state"]["id"]
    pick["github_issue"] = selection.github_issue_number(issue)
    Path(os.environ["PICK_FILE"]).write_text(json.dumps(pick))
    write_picked(True)
    outcome = "dry run, not claimed" if dry_run else "claimed: moved to Dispatched"
    print(f"Picked {issue['identifier']} ({outcome}).")

    return 0


if __name__ == "__main__":
    sys.exit(main())
