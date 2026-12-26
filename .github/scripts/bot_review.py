#!/usr/bin/env python3
# Post the volley-reviewer bot's synthesis review on a PR, or with DISMISS dismiss and hide its own APPROVED reviews.
# Inputs come from the environment as its workflows set them. --dry-run plans, --withdraw takes approval back.
import base64
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from dataclasses import dataclass

from sync_bot_approved_label import GithubError, github_api, sync_label

DISMISS = "DISMISS"
DEFAULT_DISMISS_MESSAGE = "Changes requested"
# The webhook's spelling, from GitHub's OpenAPI description.
FAILED_CHECKS_REASON = "CI_FAILURE"
FAILED_CHECKS_MESSAGE = (
    "The merge queue removed this PR because its checks failed on the combined result with main."
)
BACK_TO_DRAFT_MESSAGE = "This PR went back to draft, so the earlier approval no longer stands."

TIMESTAMP_PATTERN = r"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z"

HIDE_MUTATION = """
mutation($id: ID!) {
  minimizeComment(input: {subjectId: $id, classifier: OUTDATED}) {
    minimizedComment { isMinimized }
  }
}
"""


@dataclass
class Request:
    pr: str
    event: str
    body: str
    repo: str
    bot_login: str


def read_request() -> Request:
    return Request(
        pr=os.environ["PR"],
        event=os.environ["EVENT"],
        body=os.environ.get("BODY", ""),
        repo=os.environ["REPO"],
        bot_login=os.environ["BOT_LOGIN"],
    )


def require_number(pr: str) -> None:
    if not re.fullmatch(r"[0-9]+", pr):
        sys.exit(f"PR must be a number, got: {pr}")


def require_timestamp(event_time: str) -> None:
    if not re.fullmatch(TIMESTAMP_PATTERN, event_time):
        sys.exit(f"EVENT_TIME must be YYYY-MM-DDTHH:MM:SSZ, got: {event_time!r}")


def is_dry_run() -> bool:
    return "--dry-run" in sys.argv[1:]


def base64url(raw: bytes) -> str:
    return base64.urlsafe_b64encode(raw).decode().rstrip("=")


def jwt_signing_input(app_id: str) -> str:
    now = int(time.time())
    header = base64url(json.dumps({"alg": "RS256", "typ": "JWT"}).encode())
    claims = {"iat": now - 10, "exp": now + 300, "iss": app_id}

    return f"{header}.{base64url(json.dumps(claims).encode())}"


def write_private_key(private_key: str) -> str:
    # mkstemp creates the file private to us.
    key_descriptor, key_path = tempfile.mkstemp()

    with os.fdopen(key_descriptor, "w") as key_file:
        key_file.write(private_key)

    return key_path


def sign_with_openssl(signing_input: str, private_key: str) -> bytes:
    # The standard library has no RSA, so openssl does the signing.
    key_path = write_private_key(private_key)

    try:
        return subprocess.run(
            ["openssl", "dgst", "-sha256", "-sign", key_path, "-binary"],
            input=signing_input.encode(),
            capture_output=True,
            check=True,
        ).stdout
    finally:
        os.remove(key_path)


def sign_app_jwt(app_id: str, private_key: str) -> str:
    signing_input = jwt_signing_input(app_id)
    signature = sign_with_openssl(signing_input, private_key)

    return f"{signing_input}.{base64url(signature)}"


def mask_in_log(secret: str) -> None:
    print(f"::add-mask::{secret}", flush=True)


def find_installation_id(app_jwt: str, repo: str) -> int:
    installation = github_api(app_jwt, f"repos/{repo}/installation", bearer=True)

    return installation["id"]


def create_installation_token(app_jwt: str, installation_id: int) -> str:
    minted = github_api(
        app_jwt,
        "--method",
        "POST",
        f"app/installations/{installation_id}/access_tokens",
        bearer=True,
    )

    return minted["token"]


def mint_installation_token(app_id: str, private_key: str, repo: str) -> str:
    app_jwt = sign_app_jwt(app_id, private_key)
    # Masked before the first gh call, so a failure cannot leak it.
    mask_in_log(app_jwt)

    installation_id = find_installation_id(app_jwt, repo)

    return create_installation_token(app_jwt, installation_id)


def list_reviews(token: str, request: Request) -> list[dict]:
    pages = github_api(
        token, "--paginate", "--slurp", f"repos/{request.repo}/pulls/{request.pr}/reviews"
    )

    return [review for page in pages for review in page]


def is_approval_by(review: dict, bot_login: str) -> bool:
    # A deleted account leaves a null user, which is never the bot.
    author_login = (review["user"] or {}).get("login")

    return author_login == bot_login and review["state"] == "APPROVED"


def own_approvals(token: str, request: Request, submitted_by: str | None) -> list[dict]:
    approvals = [
        review for review in list_reviews(token, request) if is_approval_by(review, request.bot_login)
    ]

    if submitted_by is None:
        return approvals

    for review in approvals:

        if review["submitted_at"] > submitted_by:
            print(
                f"Spared review {review['id']} on PR #{request.pr}, "
                f"submitted {review['submitted_at']}, after {submitted_by}."
            )

    # GitHub writes every timestamp in one UTC format, so they order as text.
    return [review for review in approvals if review["submitted_at"] <= submitted_by]


def dismiss_review(token: str, request: Request, review_id: int, message: str) -> None:
    github_api(
        token,
        "--method",
        "PUT",
        f"repos/{request.repo}/pulls/{request.pr}/reviews/{review_id}/dismissals",
        "-f",
        f"message={message}",
        "-f",
        f"event={DISMISS}",
    )


def hide_review(token: str, node_id: str) -> None:
    response = github_api(token, "graphql", "-f", f"query={HIDE_MUTATION}", "-f", f"id={node_id}")

    if not response or "errors" in response:
        raise GithubError(f"GraphQL refused: {json.dumps(response)}")

    if response["data"]["minimizeComment"]["minimizedComment"]["isMinimized"] is not True:
        raise GithubError("GitHub did not mark the review as minimised")


def dismiss_and_hide(token: str, request: Request, review: dict, message: str) -> bool:
    """Dismiss one review, then hide it. True only when both worked."""
    review_id = review["id"]

    try:
        dismiss_review(token, request, review_id, message)
    except GithubError as error:
        print(
            f"Failed to dismiss review {review_id} on PR #{request.pr}: {error}",
            file=sys.stderr,
        )

        return False

    print(f"Dismissed review {review_id} on PR #{request.pr}.")

    try:
        hide_review(token, review["node_id"])
    except GithubError as error:
        print(
            f"Dismissed review {review_id} but failed to hide it on PR #{request.pr}: {error}",
            file=sys.stderr,
        )

        return False

    print(f"Hid review {review_id} on PR #{request.pr} as outdated.")

    return True


def dismiss_own_approvals(token: str, request: Request, submitted_by: str | None = None) -> int:
    message = request.body or DEFAULT_DISMISS_MESSAGE
    approvals = own_approvals(token, request, submitted_by)

    if not approvals:
        print(f"Nothing to dismiss by {request.bot_login} on PR #{request.pr}.")

        return 0

    outcomes = [dismiss_and_hide(token, request, review, message) for review in approvals]

    return 0 if all(outcomes) else 1


def head_sha_of(token: str, request: Request) -> str:
    pull_request = github_api(token, f"repos/{request.repo}/pulls/{request.pr}")

    return pull_request["head"]["sha"]


def submit_review(token: str, request: Request, head_sha: str) -> None:
    github_api(
        token,
        "--method",
        "POST",
        f"repos/{request.repo}/pulls/{request.pr}/reviews",
        "-f",
        f"commit_id={head_sha}",
        "-f",
        f"event={request.event}",
        "-f",
        f"body={request.body}",
    )


def post_review(token: str, request: Request) -> int:
    head_sha = head_sha_of(token, request)
    submit_review(token, request, head_sha)

    print(
        f"Posted {request.event} review on PR #{request.pr} as {request.bot_login} "
        f"(head {head_sha})."
    )

    return 0


def withdrawal_message(action: str, reason: str) -> str | None:
    """The dismissal message for a pull request event, or None when the approval stays."""

    if action == "converted_to_draft":
        return BACK_TO_DRAFT_MESSAGE

    if action == "dequeued" and reason == FAILED_CHECKS_REASON:
        return FAILED_CHECKS_MESSAGE

    return None


def withdraw_approval() -> int:
    """Dismiss and unlabel with GH_TOKEN, sparing any approval submitted after EVENT_TIME."""
    action = os.environ["ACTION"]
    reason = os.environ.get("REASON", "")
    message = withdrawal_message(action, reason)

    if message is None:
        print(f"Action {action!r} with reason {reason!r} keeps the approval.")

        return 0

    event_time = os.environ["EVENT_TIME"]
    request = Request(
        pr=os.environ["PR"],
        event=DISMISS,
        body=message,
        repo=os.environ["REPO"],
        bot_login=os.environ["BOT_LOGIN"],
    )
    require_number(request.pr)
    require_timestamp(event_time)

    if is_dry_run():
        print(
            f"Dry run: would dismiss the approvals by {request.bot_login} on PR #{request.pr} "
            f"in {request.repo} submitted by {event_time} and sync the label."
        )

        return 0

    token = os.environ["GH_TOKEN"]
    print(f"Action {action!r}, so dismissing approvals submitted by {event_time}.")
    exit_code = dismiss_own_approvals(token, request, event_time)

    # GITHUB_TOKEN's dismissal fires no event, so the label workflow never runs for it.
    sync_label(token, request.repo, request.pr, request.bot_login)

    return exit_code


def main() -> int:
    if "--withdraw" in sys.argv[1:]:
        return withdraw_approval()

    request = read_request()
    require_number(request.pr)

    if is_dry_run():
        print(
            f"Dry run: would {request.event} on PR #{request.pr} "
            f"in {request.repo} as {request.bot_login}."
        )

        return 0

    token = mint_installation_token(os.environ["APP_ID"], os.environ["APP_KEY"], request.repo)
    # Tells the runner to hide the token in every later log line.
    mask_in_log(token)

    if request.event == DISMISS:
        exit_code = dismiss_own_approvals(token, request)
    else:
        exit_code = post_review(token, request)

    # Derived from the PR as it stands, so it also fixes drift after any event.
    # The label is informational, so a failed sync never changes the review's outcome.
    try:
        sync_label(token, request.repo, request.pr, request.bot_login)
    except GithubError as error:
        print(f"Warning: zaphod-approved label sync failed: {error}", file=sys.stderr)

    return exit_code


if __name__ == "__main__":
    try:
        sys.exit(main())
    except GithubError as error:
        sys.exit(f"gh api failed: {error}")
