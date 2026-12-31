"""Mark a bug as claimed by the bot, and return the bugs that a broken run left claimed.
The mark is an attachment on the issue, as the bot's moves look like its key owner's in Linear."""

from datetime import datetime, timedelta

import selection
from issue_state import move_issue
from raise_carnivals import post_graphql

CLAIM_TITLE = "Claimed by the bug bot"
RUN_ADDRESS_START = "https://github.com/shuck-dev/volley/actions/runs/"
# The bot moves the bug straight after marking it, so a later move is a person's.
CLAIM_MOVE_WINDOW = timedelta(minutes=2)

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
      id url metadata createdAt
      issue {
        id identifier state { id } assignee { id }
        attachments { nodes { url } }
        history(first: 20) { nodes { createdAt toState { id } } }
      }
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


def is_claim(attachment):
    """Return whether the bot made the attachment, since anyone can give one the same title."""

    prior_state_id = (attachment["metadata"] or {}).get("prior_state_id")

    return attachment["url"].startswith(RUN_ADDRESS_START) and prior_state_id in selection.ELIGIBLE_STATE_IDS


def find_claims(api_key):
    attachments = post_graphql(api_key, CLAIMS_QUERY, {"title": CLAIM_TITLE})["attachments"]["nodes"]

    return [attachment for attachment in attachments if is_claim(attachment)]


def delete_claim(api_key, claim):
    data = post_graphql(api_key, DELETE_MUTATION, {"id": claim["id"]})

    if data["attachmentDelete"]["success"] is not True:
        raise RuntimeError(f"Linear reported success false removing the claim on {claim['issue']['identifier']}")


def clear_claims(api_key, issue_id):
    """Remove the claim from one issue, once its run has settled where it goes."""

    for claim in find_claims(api_key):
        if claim["issue"]["id"] == issue_id:
            delete_claim(api_key, claim)


def was_moved_by_bot_alone(claim):
    """Return whether nobody has moved the bug since the bot did, straight after its claim.

    No move at all counts too, as Linear can fold the bot's into one made just before the claim."""

    claimed_at = datetime.fromisoformat(claim["createdAt"])
    moves = [
        datetime.fromisoformat(change["createdAt"])
        for change in claim["issue"]["history"]["nodes"]
        if change["toState"] and datetime.fromisoformat(change["createdAt"]) >= claimed_at
    ]

    return not moves or (len(moves) == 1 and moves[0] - claimed_at <= CLAIM_MOVE_WINDOW)


def is_stuck(claim):
    """Return whether the claimed bug still waits where the bot left it, so a person's change or a pull request wins."""

    issue = claim["issue"]

    return (
        issue["state"]["id"] == selection.DISPATCHED_STATE_ID
        and issue["assignee"] is None
        and not selection.has_linked_pull_request(issue)
        and was_moved_by_bot_alone(claim)
    )


def return_stuck_bugs(api_key):
    """Return every bug an earlier run left claimed, and give their identifiers. Only one run goes at a time.

    A bug that fails keeps its claim for the next run, and does not hold up the rest."""

    returned = []

    for claim in find_claims(api_key):
        identifier = claim["issue"]["identifier"]

        try:
            if is_stuck(claim):
                move_issue(api_key, claim["issue"]["id"], claim["metadata"]["prior_state_id"])
                returned.append(identifier)

            delete_claim(api_key, claim)
        except RuntimeError as error:
            print(f"::error::Could not settle the claim on {identifier}. {error}")

    return returned
