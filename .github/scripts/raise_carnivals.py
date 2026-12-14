#!/usr/bin/env python3
"""Raise each open carnival issue in Linear to Urgent once it is due.

A carnival is an open issue on team SH labelled `carnival`. Open means a backlog,
unstarted or started status, so a Retired, Closed or Completed carnival is never
touched. A carnival due today or earlier that is not already Urgent is raised.

Reads LINEAR_API_KEY from the environment. Exits non-zero when any request fails,
Linear returns errors or unreadable JSON, or an update reports success false.
"""

import json
import os
import sys
import urllib.error
import urllib.request
from datetime import UTC, datetime

LINEAR_URL = "https://api.linear.app/graphql"
TEAM_KEY = "SH"
LABEL_NAME = "carnival"
OPEN_STATE_TYPES = ["backlog", "unstarted", "started"]
URGENT = 1
PAGE_SIZE = 100

OPEN_CARNIVALS_QUERY = """
query($teamKey: String!, $labelName: String!, $stateTypes: [String!]!, $pageSize: Int!) {
  issues(first: $pageSize, filter: {
    team: { key: { eq: $teamKey } },
    labels: { name: { eqIgnoreCase: $labelName } },
    state: { type: { in: $stateTypes } }
  }) {
    pageInfo { hasNextPage }
    nodes { id identifier priority dueDate }
  }
}
"""

RAISE_MUTATION = """
mutation($id: String!, $priority: Int!) {
  issueUpdate(id: $id, input: { priority: $priority }) { success }
}
"""


def post_graphql(api_key, query, variables):
    request = urllib.request.Request(
        LINEAR_URL,
        data=json.dumps({"query": query, "variables": variables}).encode(),
        headers={"Authorization": api_key, "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            body = response.read().decode()
    except urllib.error.HTTPError as error:
        raise RuntimeError(f"Linear request failed: {error} {error.read().decode()}") from error
    except (urllib.error.URLError, TimeoutError) as error:
        raise RuntimeError(f"Linear request failed: {error}") from error

    try:
        payload = json.loads(body)
    except json.JSONDecodeError as error:
        raise RuntimeError(f"Linear returned unreadable JSON: {body!r}") from error

    if not isinstance(payload, dict) or payload.get("errors") or payload.get("data") is None:
        raise RuntimeError(f"Linear returned errors: {body}")

    return payload["data"]


def find_open_carnivals(api_key):
    data = post_graphql(
        api_key,
        OPEN_CARNIVALS_QUERY,
        {
            "teamKey": TEAM_KEY,
            "labelName": LABEL_NAME,
            "stateTypes": OPEN_STATE_TYPES,
            "pageSize": PAGE_SIZE,
        },
    )

    if data["issues"]["pageInfo"]["hasNextPage"]:
        print(f"::warning::More than {PAGE_SIZE} open carnivals, only the first page was read.")

    return data["issues"]["nodes"]


def select_to_raise(carnivals, today):
    # A carnival lowered by hand after its due day is raised again on purpose.
    # Retire a carnival to skip it.
    return [
        carnival
        for carnival in carnivals
        if carnival["dueDate"] and carnival["dueDate"] <= today and carnival["priority"] != URGENT
    ]


def raise_to_urgent(api_key, carnival):
    data = post_graphql(api_key, RAISE_MUTATION, {"id": carnival["id"], "priority": URGENT})

    if data["issueUpdate"]["success"] is not True:
        raise RuntimeError("Linear reported success false")


def main():
    api_key = os.environ["LINEAR_API_KEY"]
    today = datetime.now(UTC).date().isoformat()

    carnivals = find_open_carnivals(api_key)
    print(f"{len(carnivals)} open carnival issues found.")
    to_raise = select_to_raise(carnivals, today)

    if not to_raise:
        print(f"No open carnival due on or before {today} needs raising.")

        return 0

    failures = 0

    for carnival in to_raise:
        try:
            raise_to_urgent(api_key, carnival)
        except RuntimeError as error:
            print(f"::error::{carnival['identifier']} could not be raised to Urgent: {error}")
            failures += 1
        else:
            print(f"{carnival['identifier']}: priority {carnival['priority']} -> {URGENT} (Urgent)")

    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
