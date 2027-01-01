"""The pure rules of the overnight bug bot: which bugs it may take and in what order."""

import re

TEAM_KEY = "SH"
READY_STATE_ID = "3db79f36-2f0e-4952-91fe-dea458d1a69f"
VAULT_STATE_ID = "d41fb73e-32af-40b2-a7e5-5052900ab0fc"
ELIGIBLE_STATE_IDS = (READY_STATE_ID, VAULT_STATE_ID)
DISPATCHED_STATE_ID = "671b8c1c-7337-4a4a-a48d-4806706fa4b5"

BUG_LABEL = "bug"
BUG_LABEL_GROUP = "tech"

# With this many open pull requests carrying the bug label, the bot takes no more bugs.
OPEN_PULL_REQUEST_LIMIT = 5

NO_PRIORITY = 0

# Ends the title of the document the bot leaves on a bug, and the picker skips a bug holding one.
BOT_DOCUMENT_SUFFIX = "(bug bot)"

RUN_ADDRESS_START = "https://github.com/shuck-dev/volley/actions/runs/"
GITHUB_ISSUE_ADDRESS = re.compile(r"https://github\.com/shuck-dev/volley/issues/([0-9]+)")


def has_bug_label(issue):
    return any(
        label["name"].lower() == BUG_LABEL
        and (label.get("parent") or {}).get("name", "").lower() == BUG_LABEL_GROUP
        for label in issue["labels"]["nodes"]
    )


def has_linked_pull_request(issue):
    return any("/pull/" in attachment["url"] for attachment in issue["attachments"]["nodes"])


def github_issue_number(issue):
    """Return the number of the GitHub issue Linear syncs this one to, or None when it has none."""

    matches = (
        GITHUB_ISSUE_ADDRESS.fullmatch(attachment["url"])
        for attachment in issue["attachments"]["nodes"]
    )

    return next((int(match[1]) for match in matches if match), None)


def has_bot_document(issue):
    """Return whether the bot left a document on the issue, as the query fetches only those."""

    return bool(issue["documents"]["nodes"])


def refusal_reasons(issue):
    """Return why the bot may not take the issue, one phrase for each rule it fails."""

    rules = (
        (issue["state"]["id"] not in ELIGIBLE_STATE_IDS, "is not in Ready or the Vault"),
        (issue["assignee"] is not None, "has an assignee"),
        (not has_bug_label(issue), f"has no `{BUG_LABEL}` label in the `{BUG_LABEL_GROUP}` group"),
        (has_linked_pull_request(issue), "has a linked pull request"),
        (github_issue_number(issue) is None, "has no GitHub issue for a pull request to name"),
        (
            has_bot_document(issue),
            "holds a bug bot document (delete the document to allow a retry)",
        ),
    )

    return [reason for failed, reason in rules if failed]


def is_eligible(issue):
    return not refusal_reasons(issue)


def priority_rank(issue):
    """Rank urgent first and no priority last, as Linear numbers urgent 1 and none 0."""

    priority = issue["priority"]

    return (priority == NO_PRIORITY, priority)


def order_candidates(issues):
    """Return the eligible issues by priority, then oldest first."""

    eligible = [issue for issue in issues if is_eligible(issue)]

    return sorted(eligible, key=lambda issue: (priority_rank(issue), issue["createdAt"]))
