#!/usr/bin/env python3
"""Raise each open carnival issue in Linear to Urgent once it is due.

Reads LINEAR_API_KEY from the environment and exits non-zero when any update fails.
"""

import http.client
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
# A cut-off answer is no OSError, and an unusable header or undecodable body is a ValueError.
TRANSPORT_ERRORS = (OSError, http.client.HTTPException, ValueError)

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


def read_error_body(error):
    try:
        return error.read().decode()
    except TRANSPORT_ERRORS:
        return ""


def without_key(text, api_key):
    return text.replace(api_key, "[redacted]") if api_key else text


def describe_failure(error, api_key):
    """Return the error's type, with its message only when that cannot hold the key in escaped form."""

    name = type(error).__name__

    # Some classes are an OSError and one of these too, so these are ruled out first.
    if isinstance(error, (ValueError, http.client.HTTPException)):
        return name

    return f"{name} {without_key(str(error), api_key)}"


def post_graphql(api_key, query, variables):
    request = urllib.request.Request(
        LINEAR_URL,
        data=json.dumps({"query": query, "variables": variables}).encode(),
        headers={"Authorization": api_key, "Content-Type": "application/json"},
    )
    # No cause is chained and every echo is redacted, as a traceback reaches a public log.
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            body = response.read().decode()
    except urllib.error.HTTPError as error:
        answer = without_key(f"{error} {read_error_body(error)}", api_key)
        raise RuntimeError(f"Linear request failed: {answer}") from None
    except TRANSPORT_ERRORS as error:
        raise RuntimeError(f"Linear request failed: {describe_failure(error, api_key)}") from None

    body = without_key(body, api_key)

    try:
        payload = json.loads(body)
    except json.JSONDecodeError:
        raise RuntimeError(f"Linear returned unreadable JSON: {body!r}") from None

    if isinstance(payload, dict) and payload.get("errors"):
        raise RuntimeError(f"Linear returned errors: {body}")

    if not isinstance(payload, dict) or payload.get("data") is None:
        raise RuntimeError("Linear returned an unusable response")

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

    if (data.get("issueUpdate") or {}).get("success") is not True:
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
