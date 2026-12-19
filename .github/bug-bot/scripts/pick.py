#!/usr/bin/env python3
"""Pick tonight's bug for the overnight bug bot and claim it in Linear.

Reads its settings from the environment, as bug-bot.yml sets them, and writes pick.json for the later jobs.
The ledger lives in Linear comments so it outlives a cache and Josh can read it on the issue itself.
"""

import json
import os
import sys
from datetime import UTC, datetime
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import selection
from raise_carnivals import post_graphql

CANDIDATES_QUERY = """
query($teamKey: String!, $stateIds: [ID!]!) {
  issues(first: 100, filter: {
    team: { key: { eq: $teamKey } },
    state: { id: { in: $stateIds } },
    labels: { some: { name: { eqIgnoreCase: "bug" } } }
  }) {
    nodes {
      id identifier title description url priority createdAt
      state { id }
      assignee { id }
      labels { nodes { id name parent { name } } }
      attachments { nodes { url } }
    }
  }
}
"""

LEDGER_QUERY = """
query($phrase: String!) {
  comments(first: 100, filter: { body: { contains: $phrase } }) { nodes { id body } }
}
"""

FIND_LABEL_QUERY = """
query($name: String!) { issueLabels(first: 1, filter: { name: { eq: $name } }) { nodes { id } } }
"""

CREATE_LABEL_MUTATION = """
mutation($name: String!, $teamId: String!) {
  issueLabelCreate(input: { name: $name, teamId: $teamId }) { issueLabel { id } }
}
"""

ADD_LABEL_MUTATION = """
mutation($id: String!, $labelId: String!) { issueAddLabel(id: $id, labelId: $labelId) { success } }
"""

CLAIM_COMMENT_MUTATION = """
mutation($issueId: String!, $body: String!) {
  commentCreate(input: { issueId: $issueId, body: $body }) { comment { id } }
}
"""


def read_ledger(api_key, night):
    """Return how many bugs tonight's runs claimed and how many tokens they reported."""

    claims = post_graphql(api_key, LEDGER_QUERY, {"phrase": f"{selection.CLAIM_PHRASE} {night}"})
    ledgers = post_graphql(api_key, LEDGER_QUERY, {"phrase": f"{selection.LEDGER_PHRASE} {night}"})
    token_total = sum(selection.tokens_in_ledger_comment(comment["body"]) for comment in ledgers["comments"]["nodes"])

    return len(claims["comments"]["nodes"]), token_total


def find_candidates(api_key):
    data = post_graphql(
        api_key,
        CANDIDATES_QUERY,
        {"teamKey": selection.TEAM_KEY, "stateIds": list(selection.ELIGIBLE_STATE_IDS)},
    )

    return selection.order_candidates(data["issues"]["nodes"])


def ensure_claim_label(api_key):
    found = post_graphql(api_key, FIND_LABEL_QUERY, {"name": selection.CLAIM_LABEL})["issueLabels"]["nodes"]

    if found:
        return found[0]["id"]

    created = post_graphql(
        api_key, CREATE_LABEL_MUTATION, {"name": selection.CLAIM_LABEL, "teamId": selection.TEAM_ID}
    )

    return created["issueLabelCreate"]["issueLabel"]["id"]


def claim(api_key, issue, night, run_url):
    """Label the issue and note the claim, before any model sees it. Returns the label and comment ids."""

    label_id = ensure_claim_label(api_key)
    post_graphql(api_key, ADD_LABEL_MUTATION, {"id": issue["id"], "labelId": label_id})
    comment = post_graphql(
        api_key,
        CLAIM_COMMENT_MUTATION,
        {"issueId": issue["id"], "body": selection.claim_line(night, run_url)},
    )

    return label_id, comment["commentCreate"]["comment"]["id"]


def write_outputs(picked, identifier, claimed):
    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write(f"picked={str(picked).lower()}\nidentifier={identifier}\nclaimed={str(claimed).lower()}\n")


def stop(reason):
    print(f"No bug taken: {reason}")
    write_outputs(False, "", False)

    return 0


def main():
    api_key = os.environ["LINEAR_API_KEY"]
    dry_run = os.environ["DRY_RUN"] == "true"
    wanted_identifier = os.environ.get("ISSUE", "").strip().upper()
    now = datetime.now(UTC)
    night = selection.night_of(now)

    if os.environ["RESPECT_WINDOW"] == "true" and not selection.in_window(now):
        return stop("outside 04:00 to 07:59 London.")

    claim_count, token_total = read_ledger(api_key, night)
    token_cap = int(os.environ["NIGHTLY_TOKEN_CAP"])

    if selection.night_is_full(claim_count, token_total, token_cap):
        return stop(f"night {night} is full ({claim_count} claimed, {token_total} of {token_cap} tokens).")

    candidates = find_candidates(api_key)

    if wanted_identifier:
        candidates = [issue for issue in candidates if issue["identifier"] == wanted_identifier]

    if not candidates:
        return stop(f"no eligible bug{' named ' + wanted_identifier if wanted_identifier else ''}.")

    issue = candidates[0]
    label_id, claim_comment_id = ("", "") if dry_run else claim(api_key, issue, night, os.environ["RUN_URL"])
    pick = {
        "id": issue["id"],
        "identifier": issue["identifier"],
        "title": issue["title"],
        "description": issue["description"] or "",
        "url": issue["url"],
        "night": night,
        "claim_label_id": label_id,
        "claim_comment_id": claim_comment_id,
    }
    Path(os.environ["PICK_FILE"]).write_text(json.dumps(pick))
    write_outputs(True, issue["identifier"], not dry_run)
    print(f"Picked {issue['identifier']} for night {night}{' (dry run, not claimed)' if dry_run else ''}.")

    return 0


if __name__ == "__main__":
    sys.exit(main())
