#!/usr/bin/env python3
"""Pick the next bug for the overnight bug bot and write pick.json for the later jobs.
A real run claims the bug by moving it to Dispatched; a dry run changes nothing in Linear."""

import json
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import selection
from issue_state import move_issue
from raise_carnivals import post_graphql

CANDIDATES_QUERY = """
query($teamKey: String!, $stateIds: [ID!]!, $bugLabel: String!, $botDocumentSuffix: String!, $after: String) {
  issues(first: 100, after: $after, filter: {
    team: { key: { eq: $teamKey } },
    state: { id: { in: $stateIds } },
    labels: { some: { name: { eqIgnoreCase: $bugLabel } } }
  }) {
    pageInfo { hasNextPage endCursor }
    nodes {
      id identifier title description priority createdAt
      state { id }
      assignee { id }
      labels { nodes { name parent { name } } }
      attachments { nodes { url } }
      documents(first: 1, filter: { title: { endsWith: $botDocumentSuffix } }) { nodes { id } }
    }
  }
}
"""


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


def write_picked(picked):
    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write(f"picked={str(picked).lower()}\n")


def decline_to_pick(reason):
    print(f"No bug taken: {reason}")
    write_picked(False)

    return 0


def main():
    dry_run = os.environ["DRY_RUN"] == "true"
    candidates = find_candidates(os.environ["LINEAR_API_KEY"])
    wanted_identifier = os.environ.get("ISSUE", "").strip().upper()

    if wanted_identifier:
        candidates = [issue for issue in candidates if issue["identifier"] == wanted_identifier]

    if not candidates:
        named = f" named {wanted_identifier}" if wanted_identifier else ""

        return decline_to_pick(f"no eligible bug{named}.")

    issue = candidates[0]

    if not dry_run:
        move_issue(os.environ["LINEAR_API_KEY"], issue["id"], selection.DISPATCHED_STATE_ID)

    pick = {key: issue[key] for key in ("id", "identifier", "title")}
    pick["description"] = issue["description"] or ""
    pick["prior_state_id"] = issue["state"]["id"]
    Path(os.environ["PICK_FILE"]).write_text(json.dumps(pick))
    write_picked(True)
    outcome = "dry run, not claimed" if dry_run else "claimed: moved to Dispatched"
    print(f"Picked {issue['identifier']} ({outcome}).")

    return 0


if __name__ == "__main__":
    sys.exit(main())
