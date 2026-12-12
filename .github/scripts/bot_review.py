#!/usr/bin/env python3
# Post, or dismiss, the volley-reviewer bot's synthesis review on a PR.
# Reads its inputs from the environment, as bot-review.yml sets them.
# Pass --dry-run to check the inputs and print the plan without touching GitHub.
import base64
import json
import os
import re
import subprocess
import sys
import tempfile
import time

DISMISS = "DISMISS"
DEFAULT_DISMISS_MESSAGE = "Changes requested"

HIDE_MUTATION = """
mutation($id: ID!) {
  minimizeComment(input: {subjectId: $id, classifier: OUTDATED}) {
    minimizedComment { isMinimized }
  }
}
"""


def base64url(raw: bytes) -> str:
    return base64.urlsafe_b64encode(raw).decode().rstrip("=")


def require_number(pr: str) -> None:
    if not re.fullmatch(r"[0-9]+", pr):
        sys.exit(f"PR must be a number, got: {pr}")


def sign_app_jwt(app_id: str, private_key: str) -> str:
    # The standard library has no RSA, so openssl does the signing.
    now = int(time.time())
    header = base64url(json.dumps({"alg": "RS256", "typ": "JWT"}).encode())
    claims = {"iat": now - 10, "exp": now + 300, "iss": app_id}
    payload = base64url(json.dumps(claims).encode())
    signing_input = f"{header}.{payload}".encode()

    # mkstemp creates the file private to us, and it is removed straight after signing.
    key_descriptor, key_path = tempfile.mkstemp()
    try:
        with os.fdopen(key_descriptor, "w") as key_file:
            key_file.write(private_key)

        signature = subprocess.run(
            ["openssl", "dgst", "-sha256", "-sign", key_path, "-binary"],
            input=signing_input,
            capture_output=True,
            check=True,
        ).stdout
    finally:
        os.remove(key_path)

    return f"{header}.{payload}.{base64url(signature)}"


class GithubError(Exception):
    """A failed `gh api` call. It carries gh's stderr and never the command line."""


def github_api(credential: str, *arguments: str, bearer: bool = False):
    """Call `gh api` with a JWT or installation token and return the parsed JSON response."""
    command = ["gh", "api", *arguments]

    if bearer:
        command += ["-H", f"Authorization: Bearer {credential}"]

    # The App key is not needed past signing, so the child never sees it.
    child_environment = {
        name: value for name, value in os.environ.items() if name not in ("APP_ID", "APP_KEY")
    }
    child_environment["GH_TOKEN"] = credential

    try:
        result = subprocess.run(
            command,
            env=child_environment,
            capture_output=True,
            text=True,
            check=True,
        )
    except subprocess.CalledProcessError as error:
        # The command line holds the JWT, so only the stderr is passed on.
        raise GithubError(error.stderr.strip() or "gh api failed") from None

    return json.loads(result.stdout) if result.stdout.strip() else None


def mint_installation_token(app_id: str, private_key: str, repo: str) -> str:
    app_jwt = sign_app_jwt(app_id, private_key)
    # Masked before the first gh call, so a failure cannot leak it.
    print(f"::add-mask::{app_jwt}", flush=True)

    installation = github_api(app_jwt, f"repos/{repo}/installation", bearer=True)
    minted = github_api(
        app_jwt,
        "--method",
        "POST",
        f"app/installations/{installation['id']}/access_tokens",
        bearer=True,
    )

    return minted["token"]


def approvals_by(token: str, repo: str, pr: str, bot_login: str) -> list[dict]:
    pages = github_api(token, "--paginate", "--slurp", f"repos/{repo}/pulls/{pr}/reviews")
    reviews = [review for page in pages for review in page]

    return [
        review
        for review in reviews
        if (review["user"] or {}).get("login") == bot_login and review["state"] == "APPROVED"
    ]


def dismiss_review(token: str, repo: str, pr: str, review_id: int, message: str) -> bool:
    try:
        github_api(
            token,
            "--method",
            "PUT",
            f"repos/{repo}/pulls/{pr}/reviews/{review_id}/dismissals",
            "-f",
            f"message={message}",
            "-f",
            f"event={DISMISS}",
        )
    except GithubError:
        return False

    return True


def hide_review(token: str, node_id: str) -> bool:
    try:
        response = github_api(
            token, "graphql", "-f", f"query={HIDE_MUTATION}", "-f", f"id={node_id}"
        )
    except GithubError:
        return False

    if not response or "errors" in response:
        return False

    return response["data"]["minimizeComment"]["minimizedComment"]["isMinimized"] is True


def dismiss_own_approvals(token: str, repo: str, pr: str, bot_login: str, body: str) -> int:
    message = body or DEFAULT_DISMISS_MESSAGE
    approvals = approvals_by(token, repo, pr, bot_login)

    if not approvals:
        print(f"No APPROVED reviews by {bot_login} on PR #{pr}; nothing to dismiss.")

        return 0

    exit_code = 0

    for review in approvals:
        review_id = review["id"]

        if not dismiss_review(token, repo, pr, review_id, message):
            print(f"Failed to dismiss review {review_id} on PR #{pr}.", file=sys.stderr)
            exit_code = 1
            continue

        print(f"Dismissed review {review_id} on PR #{pr}.")

        if hide_review(token, review["node_id"]):
            print(f"Hid review {review_id} on PR #{pr} as outdated.")
        else:
            print(
                f"Dismissed review {review_id} but failed to hide it on PR #{pr}.",
                file=sys.stderr,
            )
            exit_code = 1

    return exit_code


def post_review(token: str, repo: str, pr: str, event: str, body: str, bot_login: str) -> int:
    pull_request = github_api(token, f"repos/{repo}/pulls/{pr}")
    head_sha = pull_request["head"]["sha"]

    github_api(
        token,
        "--method",
        "POST",
        f"repos/{repo}/pulls/{pr}/reviews",
        "-f",
        f"commit_id={head_sha}",
        "-f",
        f"event={event}",
        "-f",
        f"body={body}",
    )
    print(f"Posted {event} review on PR #{pr} as {bot_login} (head {head_sha}).")

    return 0


def main() -> int:
    pr = os.environ["PR"]
    event = os.environ["EVENT"]
    body = os.environ.get("BODY", "")
    repo = os.environ["REPO"]
    bot_login = os.environ["BOT_LOGIN"]

    require_number(pr)

    if "--dry-run" in sys.argv[1:]:
        print(f"Dry run: would {event} on PR #{pr} in {repo} as {bot_login}.")

        return 0

    token = mint_installation_token(os.environ["APP_ID"], os.environ["APP_KEY"], repo)
    # Tells the runner to hide the token in every later log line.
    print(f"::add-mask::{token}", flush=True)

    if event == DISMISS:
        return dismiss_own_approvals(token, repo, pr, bot_login, body)

    return post_review(token, repo, pr, event, body, bot_login)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except GithubError as error:
        sys.exit(f"gh api failed: {error}")
