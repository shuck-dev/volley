#!/usr/bin/env python3
# Make the zaphod-approved label match the volley-reviewer bot's latest verdict on the PR's current head.
# It decides from the PR state alone so a re-run changes nothing, and reads PR, REPO, BOT_LOGIN and GH_TOKEN from the environment.
import json
import os
import re
import subprocess
import sys

LABEL_NAME = "zaphod-approved"
LABEL_COLOUR = "0e8a16"
LABEL_DESCRIPTION = "volley-reviewer's approval stands on the current head; informational, not required"

# A COMMENTED review leaves an earlier approval standing, as GitHub treats it.
# A dismissed review is a verdict with state DISMISSED, so it replaces any earlier approval.
NON_VERDICT_STATES = ("COMMENTED", "PENDING")

# A run that read the PR before a verdict landed may write stale state, so each write is re-checked.
MAX_PASSES = 3

ADD = "add"
REMOVE = "remove"
KEEP = "keep"


class GithubError(Exception):
    """A failed `gh api` call. It carries gh's stderr and never the command line."""


def latest_verdict_by(reviews: list[dict], bot_login: str) -> dict | None:
    # The reviews API lists oldest first, and a deleted account leaves a null user.
    verdicts = [
        review
        for review in reviews
        if (review["user"] or {}).get("login") == bot_login
        and review["state"] not in NON_VERDICT_STATES
    ]

    return verdicts[-1] if verdicts else None


def approval_stands(reviews: list[dict], bot_login: str, head_sha: str) -> bool:
    verdict = latest_verdict_by(reviews, bot_login)

    if verdict is None:
        return False

    return verdict["state"] == "APPROVED" and verdict["commit_id"] == head_sha


def plan_label_change(has_label: bool, should_have_label: bool) -> str:
    if should_have_label and not has_label:
        return ADD

    if has_label and not should_have_label:
        return REMOVE

    return KEEP


def gh_environment(token: str) -> dict[str, str]:
    # The App key is not needed past minting, so the child never sees it.
    environment = {
        name: value for name, value in os.environ.items() if name not in ("APP_ID", "APP_KEY")
    }
    environment["GH_TOKEN"] = token

    return environment


def github_api(token: str, *arguments: str, bearer: bool = False):
    """Call `gh api` with an installation token or App JWT and return the parsed JSON response."""
    command = ["gh", "api", *arguments]

    if bearer:
        command += ["-H", f"Authorization: Bearer {token}"]

    try:
        result = subprocess.run(
            command,
            env=gh_environment(token),
            capture_output=True,
            text=True,
            check=True,
        )
    except subprocess.CalledProcessError as error:
        # The command line can hold the JWT, so only the stderr is passed on.
        raise GithubError(error.stderr.strip() or "gh api failed") from None

    return json.loads(result.stdout) if result.stdout.strip() else None


def fetch_pull_request(token: str, repo: str, pr: str) -> dict:
    return github_api(token, f"repos/{repo}/pulls/{pr}")


def fetch_reviews(token: str, repo: str, pr: str) -> list[dict]:
    pages = github_api(token, "--paginate", "--slurp", f"repos/{repo}/pulls/{pr}/reviews")

    return [review for page in pages for review in page]


def label_exists(token: str, repo: str) -> bool:
    pages = github_api(token, "--paginate", "--slurp", f"repos/{repo}/labels")

    return any(label["name"] == LABEL_NAME for page in pages for label in page)


def ensure_label(token: str, repo: str) -> None:
    if label_exists(token, repo):
        return

    try:
        github_api(
            token,
            "--method",
            "POST",
            f"repos/{repo}/labels",
            "-f",
            f"name={LABEL_NAME}",
            "-f",
            f"color={LABEL_COLOUR}",
            "-f",
            f"description={LABEL_DESCRIPTION}",
        )
    except GithubError:
        # A concurrent run on another PR may have created it first.
        if not label_exists(token, repo):
            raise


def add_label(token: str, repo: str, pr: str) -> None:
    ensure_label(token, repo)
    github_api(token, "--method", "POST", f"repos/{repo}/issues/{pr}/labels", "-f", f"labels[]={LABEL_NAME}")


def has_label_now(token: str, repo: str, pr: str) -> bool:
    pull_request = fetch_pull_request(token, repo, pr)

    return any(label["name"] == LABEL_NAME for label in pull_request["labels"])


def remove_label(token: str, repo: str, pr: str) -> None:
    try:
        github_api(token, "--method", "DELETE", f"repos/{repo}/issues/{pr}/labels/{LABEL_NAME}")
    except GithubError:
        # Another workflow's run may have removed it first.
        if has_label_now(token, repo, pr):
            raise


def sync_once(token: str, repo: str, pr: str, bot_login: str) -> str:
    pull_request = fetch_pull_request(token, repo, pr)
    has_label = any(label["name"] == LABEL_NAME for label in pull_request["labels"])
    reviews = fetch_reviews(token, repo, pr)
    should_have_label = approval_stands(reviews, bot_login, pull_request["head"]["sha"])
    change = plan_label_change(has_label, should_have_label)

    if change == ADD:
        add_label(token, repo, pr)
    elif change == REMOVE:
        remove_label(token, repo, pr)

    print(f"PR #{pr}: {LABEL_NAME} label {change} (approval stands: {should_have_label}).")

    return change


def sync_label(token: str, repo: str, pr: str, bot_login: str) -> str:
    """Bring the label in line with the bot's approval and return the last pass's action.

    Passes repeat until one finds nothing to change, so whichever run writes last has
    re-read the PR after every earlier write and ends on the derived state.
    """
    change = KEEP

    for _ in range(MAX_PASSES):
        change = sync_once(token, repo, pr, bot_login)

        if change == KEEP:
            return change

    print(f"PR #{pr}: label still changing after {MAX_PASSES} passes.", file=sys.stderr)

    return change


def main() -> int:
    pr = os.environ["PR"]

    if not re.fullmatch(r"[0-9]+", pr):
        sys.exit(f"PR must be a number, got: {pr}")

    sync_label(os.environ["GH_TOKEN"], os.environ["REPO"], pr, os.environ["BOT_LOGIN"])

    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except GithubError as error:
        sys.exit(f"gh api failed: {error}")
