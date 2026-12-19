"""The pure rules of the overnight bug bot: when it may run, which bugs it may take and in what order."""

from zoneinfo import ZoneInfo

LONDON = ZoneInfo("Europe/London")
WINDOW_FIRST_HOUR = 4
WINDOW_LAST_HOUR = 7

TEAM_ID = "7ae806b6-e367-499e-84e3-b556bcb7b90d"
TEAM_KEY = "SH"
READY_STATE_ID = "3db79f36-2f0e-4952-91fe-dea458d1a69f"
VAULT_STATE_ID = "d41fb73e-32af-40b2-a7e5-5052900ab0fc"
ELIGIBLE_STATE_IDS = (READY_STATE_ID, VAULT_STATE_ID)

BUG_LABEL = "bug"
BUG_LABEL_GROUP = "tech"
CLAIM_LABEL = "bot-triaged"

# The claim and ledger comments carry these phrases so the next run can count them from Linear.
CLAIM_PHRASE = "Bug bot claim: night"
LEDGER_PHRASE = "Bug bot ledger: night"

NIGHTLY_PICK_LIMIT = 5
NO_PRIORITY = 0


def night_of(moment):
    """Return the London date a run belongs to, which is one night's ledger key."""

    return moment.astimezone(LONDON).date().isoformat()


def in_window(moment):
    """Return whether the London hour is from 04:00 to 07:59."""

    return WINDOW_FIRST_HOUR <= moment.astimezone(LONDON).hour <= WINDOW_LAST_HOUR


def has_bug_label(issue):
    return any(
        label["name"].lower() == BUG_LABEL and (label.get("parent") or {}).get("name", "").lower() == BUG_LABEL_GROUP
        for label in issue["labels"]["nodes"]
    )


def has_claim_label(issue):
    return any(label["name"].lower() == CLAIM_LABEL for label in issue["labels"]["nodes"])


def has_linked_pull_request(issue):
    return any("/pull/" in attachment["url"] for attachment in issue["attachments"]["nodes"])


def is_eligible(issue):
    """Return whether the bot may take the issue: a triaged, unassigned, unclaimed bug with no PR."""

    return (
        issue["state"]["id"] in ELIGIBLE_STATE_IDS
        and issue["assignee"] is None
        and has_bug_label(issue)
        and not has_claim_label(issue)
        and not has_linked_pull_request(issue)
    )


def priority_rank(issue):
    """Rank urgent first and no priority last, as Linear numbers urgent 1 and none 0."""

    priority = issue["priority"]

    return (priority == NO_PRIORITY, priority)


def order_candidates(issues):
    """Return the eligible issues by priority, then oldest first."""

    eligible = [issue for issue in issues if is_eligible(issue)]

    return sorted(eligible, key=lambda issue: (priority_rank(issue), issue["createdAt"]))


def billable_tokens(usage):
    """Count the tokens a run spent that draw on the subscription, leaving out cheap cache reads."""

    return sum(
        usage.get(field, 0)
        for field in ("input_tokens", "output_tokens", "cache_creation_input_tokens")
    )


def tokens_in_ledger_comment(body):
    """Read the token count from a ledger comment, or 0 when the comment holds none."""

    marker = "tokens "
    start = body.find(marker)

    if start == -1:
        return 0

    digits = ""

    for character in body[start + len(marker) :]:
        if not character.isdigit():
            break

        digits += character

    return int(digits) if digits else 0


def night_is_full(claim_count, token_total, token_cap):
    return claim_count >= NIGHTLY_PICK_LIMIT or token_total >= token_cap


def ledger_line(night, tokens, run_url):
    return f"_{LEDGER_PHRASE} {night}, tokens {tokens}, run {run_url}_"


def claim_line(night, run_url):
    return f"_{CLAIM_PHRASE} {night}, run {run_url}_"
