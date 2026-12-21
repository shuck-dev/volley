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


def move_issue(api_key, issue_id, state_id):
    data = post_graphql(api_key, MOVE_MUTATION, {"id": issue_id, "stateId": state_id})

    if (data.get("issueUpdate") or {}).get("success") is not True:
        raise RuntimeError(f"Linear reported success false moving {issue_id} to state {state_id}")
