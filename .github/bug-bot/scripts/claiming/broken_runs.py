"""Count the runs that broke on a bug, and stop the bot taking it again at the limit.
Each broken run is one attachment on the issue, so a run counted twice still counts once."""

import selection
from call_linear import post_graphql
from issue_state import add_attachment, create_document, delete_attachment

BROKEN_RUN_TITLE = "Broken bug bot run"
BROKEN_RUN_LIMIT = 3

MARKS_QUERY = """
query($issueId: String!) { issue(id: $issueId) { attachments { nodes { id title url } } } }
"""


def mark_address(run_url):
    """Return the address of a run's mark,
    which must differ from the claim's address for the same run."""

    # Linear updates an attachment whose address the issue holds, and the claim holds the run's own.
    return f"{run_url}/attempts/1"


def is_mark(attachment):
    """Return whether the bot made the attachment, since anyone can give one the same title."""

    return attachment["title"] == BROKEN_RUN_TITLE and attachment["url"].startswith(
        selection.RUN_ADDRESS_START
    )


def find_marks(api_key, issue_id):
    attachments = post_graphql(api_key, MARKS_QUERY, {"issueId": issue_id})["issue"]["attachments"][
        "nodes"
    ]

    return [attachment for attachment in attachments if is_mark(attachment)]


def stopped_trying_text(run_url):
    return (
        f"The bug bot stopped trying this bug, because {BROKEN_RUN_LIMIT} "
        "of its runs broke before they finished with it. "
        "A refusal, an over-long prompt, a job timeout, a cancelled "
        "run, an outage or a failed document write can break a run.\n\n"
        f"[Last bug bot run]({run_url})\n\n"
        "Delete this document to have the bot try the bug again.\n"
    )


def clear_broken_runs(api_key, issue_id, identifier):
    """Start the bug's count afresh. A failure is printed and never raised."""

    try:
        for mark in find_marks(api_key, issue_id):
            delete_attachment(api_key, mark["id"], f"clearing a broken run on {identifier}")
    except (RuntimeError, KeyError, TypeError) as error:
        print(f"::warning::Could not clear the broken runs of {identifier}. {error}")


def record_broken_run(api_key, issue_id, identifier, run_url):
    """Count the run against the bug and return what
    came of it. A failure is printed and never raised.

    At the limit the bug gets a document, which the picker skips, and its count is cleared."""

    try:
        fields = {"issueId": issue_id, "title": BROKEN_RUN_TITLE, "url": mark_address(run_url)}
        add_attachment(api_key, fields, f"counting a broken run on {identifier}")
        count = len(find_marks(api_key, issue_id))

        if count < BROKEN_RUN_LIMIT:
            return f"{identifier} has {count} of {BROKEN_RUN_LIMIT} broken runs."

        title = f"{identifier}: stopped trying {selection.BOT_DOCUMENT_SUFFIX}"
        create_document(api_key, issue_id, title, stopped_trying_text(run_url))
    except (RuntimeError, KeyError, TypeError) as error:
        print(f"::warning::Could not count the broken run of {identifier}. {error}")

        return f"The broken run of {identifier} could not be counted."

    clear_broken_runs(api_key, issue_id, identifier)

    return f"{identifier} reached {BROKEN_RUN_LIMIT} broken runs, so the bot stops trying it."
