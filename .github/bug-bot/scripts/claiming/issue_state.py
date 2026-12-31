"""The bug bot's reads and writes of one Linear issue: its state, attachments and documents."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "scripts"))

from raise_carnivals import post_graphql

MOVE_MUTATION = """
mutation($id: String!, $stateId: String!) {
  issueUpdate(id: $id, input: { stateId: $stateId }) { success }
}
"""

READ_QUERY = """
query($id: String!) { issue(id: $id) { state { id } assignee { id } } }
"""

ATTACH_MUTATION = """
mutation($input: AttachmentCreateInput!) { attachmentCreate(input: $input) { success } }
"""

DETACH_MUTATION = """
mutation($id: String!) { attachmentDelete(id: $id) { success } }
"""

DOCUMENT_MUTATION = """
mutation($input: DocumentCreateInput!) { documentCreate(input: $input) { success } }
"""


def read_issue(api_key, issue_id):
    """Return the issue's current state id and assignee id, the assignee being None when unassigned."""

    issue = post_graphql(api_key, READ_QUERY, {"id": issue_id})["issue"]

    return issue["state"]["id"], (issue["assignee"] or {}).get("id")


def move_issue(api_key, issue_id, state_id):
    data = post_graphql(api_key, MOVE_MUTATION, {"id": issue_id, "stateId": state_id})

    if (data.get("issueUpdate") or {}).get("success") is not True:
        raise RuntimeError(f"Linear reported success false moving {issue_id} to state {state_id}")


def add_attachment(api_key, fields, purpose):
    data = post_graphql(api_key, ATTACH_MUTATION, {"input": fields})

    if data["attachmentCreate"]["success"] is not True:
        raise RuntimeError(f"Linear reported success false {purpose}")


def delete_attachment(api_key, attachment_id, purpose):
    data = post_graphql(api_key, DETACH_MUTATION, {"id": attachment_id})

    if data["attachmentDelete"]["success"] is not True:
        raise RuntimeError(f"Linear reported success false {purpose}")


def create_document(api_key, issue_id, title, content):
    fields = {"issueId": issue_id, "title": title, "content": content}
    data = post_graphql(api_key, DOCUMENT_MUTATION, {"input": fields})

    if data["documentCreate"]["success"] is not True:
        raise RuntimeError("Linear reported success false for the document")
