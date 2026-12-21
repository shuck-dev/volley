"""Create, update and close the version issue."""

import json

from versions.github_cli import gh

ISSUE_TITLE = "Versions Dependabot cannot track are behind"
ISSUE_LABEL = "zaphod-dep"


def find_open_issue() -> int | None:
    listing = gh(
        "issue", "list", "--label", ISSUE_LABEL, "--state", "open",
        "--search", f'"{ISSUE_TITLE}" in:title', "--json", "number,title", "--limit", "50",
    )  # fmt: skip

    for issue in json.loads(listing):
        if issue["title"] == ISSUE_TITLE:
            return issue["number"]

    return None


def publish_issue(body: str) -> None:
    number = find_open_issue()

    if number is None:
        gh(
            "issue",
            "create",
            "--title",
            ISSUE_TITLE,
            "--label",
            ISSUE_LABEL,
            "--body-file",
            "-",
            stdin=body,
        )
        print("Created the version issue.")

        return

    gh("issue", "edit", str(number), "--body-file", "-", stdin=body)
    print(f"Updated issue #{number}.")


def close_issue_if_open() -> None:
    number = find_open_issue()

    if number is None:
        return

    gh(
        "issue",
        "close",
        str(number),
        "--comment",
        "Every tracked version is current again.",
    )
    print(f"Closed issue #{number}.")
