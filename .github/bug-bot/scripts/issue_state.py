"""Move a Linear issue to a workflow state, for the claim in pick.py and the release in report.py."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

from raise_carnivals import post_graphql

MOVE_MUTATION = """
mutation($id: String!, $stateId: String!) {
  issueUpdate(id: $id, input: { stateId: $stateId }) { success }
}
"""

READ_QUERY = """
query($id: String!) { issue(id: $id) { state { id } assignee { id } } }
"""


def read_issue(api_key, issue_id):
    """Return the issue's current state id and assignee id, the assignee being None when unassigned."""

    issue = post_graphql(api_key, READ_QUERY, {"id": issue_id})["issue"]

    return issue["state"]["id"], (issue["assignee"] or {}).get("id")


def move_issue(api_key, issue_id, state_id):
    data = post_graphql(api_key, MOVE_MUTATION, {"id": issue_id, "stateId": state_id})

    if (data.get("issueUpdate") or {}).get("success") is not True:
        raise RuntimeError(f"Linear reported success false moving {issue_id} to state {state_id}")
