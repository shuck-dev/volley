#!/usr/bin/env python3
"""Pick the next bug for the overnight bug bot and write pick.json for the later jobs.

Reads its settings from the environment, as bug-bot.yml sets them. Only dry runs are allowed for now, so
it reads Linear and changes nothing there.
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
      labels { nodes { name parent { name } } }
      attachments { nodes { url } }
    }
  }
}
"""


def find_candidates(api_key):
    data = post_graphql(
        api_key,
        CANDIDATES_QUERY,
        {"teamKey": selection.TEAM_KEY, "stateIds": list(selection.ELIGIBLE_STATE_IDS)},
    )

    return selection.order_candidates(data["issues"]["nodes"])


def write_picked(picked):
    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write(f"picked={str(picked).lower()}\n")


def stop(reason):
    print(f"No bug taken: {reason}")
    write_picked(False)

    return 0


def main():
    if os.environ["DRY_RUN"] != "true":
        print("::error::Real runs claim bugs and write back to Linear, which lands in a follow-up. Run with dry_run on.")

        return 1

    if os.environ["RESPECT_WINDOW"] == "true" and not selection.in_window(datetime.now(UTC)):
        return stop("outside 04:00 to 06:59 London.")

    candidates = find_candidates(os.environ["LINEAR_API_KEY"])
    wanted_identifier = os.environ.get("ISSUE", "").strip().upper()

    if wanted_identifier:
        candidates = [issue for issue in candidates if issue["identifier"] == wanted_identifier]

    if not candidates:
        return stop(f"no eligible bug{' named ' + wanted_identifier if wanted_identifier else ''}.")

    issue = candidates[0]
    pick = {key: issue[key] for key in ("id", "identifier", "title", "url")}
    pick["description"] = issue["description"] or ""
    Path(os.environ["PICK_FILE"]).write_text(json.dumps(pick))
    write_picked(True)
    print(f"Picked {issue['identifier']} (dry run, not claimed).")

    return 0


if __name__ == "__main__":
    sys.exit(main())
