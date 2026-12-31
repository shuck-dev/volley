"""Mark a bug as claimed by the bot, and return the bugs that a broken run left claimed.
The mark is an attachment on the issue, as the bot's moves look like its key owner's in Linear."""

import selection
from issue_state import move_issue
from raise_carnivals import post_graphql

CLAIM_TITLE = "Claimed by the bug bot"

CREATE_MUTATION = """
mutation($input: AttachmentCreateInput!) { attachmentCreate(input: $input) { success } }
"""

DELETE_MUTATION = """
mutation($id: String!) { attachmentDelete(id: $id) { success } }
"""

CLAIMS_QUERY = """
query($title: String!) {
  attachments(first: 50, filter: { title: { eq: $title } }) {
    nodes {
      id metadata
      issue { id identifier state { id } assignee { id } attachments { nodes { url } } }
    }
  }
}
"""


def mark_claimed(api_key, issue, run_url):
    """Leave the claim on the issue, holding the state to return it to."""

    fields = {
        "issueId": issue["id"],
        "title": CLAIM_TITLE,
        "url": run_url,
        "metadata": {"prior_state_id": issue["state"]["id"]},
    }
    data = post_graphql(api_key, CREATE_MUTATION, {"input": fields})

    if data["attachmentCreate"]["success"] is not True:
        raise RuntimeError(f"Linear reported success false marking {issue['identifier']} as claimed")


def find_claims(api_key):
    return post_graphql(api_key, CLAIMS_QUERY, {"title": CLAIM_TITLE})["attachments"]["nodes"]


def delete_claim(api_key, claim):
    data = post_graphql(api_key, DELETE_MUTATION, {"id": claim["id"]})

    if data["attachmentDelete"]["success"] is not True:
        raise RuntimeError(f"Linear reported success false removing the claim on {claim['issue']['identifier']}")


def clear_claims(api_key, issue_id):
    """Remove the claim from one issue, once its run has settled where it goes."""

    for claim in find_claims(api_key):
        if claim["issue"]["id"] == issue_id:
            delete_claim(api_key, claim)


def is_stuck(claim):
    """Return whether the claimed bug still waits where the bot left it, so a person's change or a pull request wins."""

    issue = claim["issue"]
    prior_state_id = (claim["metadata"] or {}).get("prior_state_id")

    return (
        issue["state"]["id"] == selection.DISPATCHED_STATE_ID
        and issue["assignee"] is None
        and not selection.has_linked_pull_request(issue)
        and prior_state_id in selection.ELIGIBLE_STATE_IDS
    )


def return_stuck_bugs(api_key):
    """Return every bug an earlier run left claimed, and give their identifiers. Only one run goes at a time."""

    returned = []

    for claim in find_claims(api_key):
        if is_stuck(claim):
            move_issue(api_key, claim["issue"]["id"], claim["metadata"]["prior_state_id"])
            returned.append(claim["issue"]["identifier"])

        delete_claim(api_key, claim)

    return returned
