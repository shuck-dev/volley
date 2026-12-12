#!/usr/bin/env python3
"""Fail when a commit on the PR branch lacks a matching Signed-off-by line.

Checks the PR's own commits: everything from the merge base of the base branch
and HEAD up to HEAD, merge commits excluded. The merge base is read fresh from
the base branch, so merging newer main into the PR does not drag main's commits
into the range.

Matching follows the DCO GitHub App: a commit passes when a Signed-off-by line's
name and email both equal, ignoring case and surrounding whitespace, the
commit's author or its committer.

Run from inside the checkout: dco_check.py --base-branch main --head-sha <sha>
(both default to the BASE_BRANCH and HEAD_SHA environment variables).
"""

import argparse
import os
import re
import subprocess
import sys
from dataclasses import dataclass

FIELD_SEP = "\x1f"
RECORD_SEP = "\x1e"
SIGNOFF_LINE = re.compile(
    r"^Signed-off-by:\s*(.*?)\s*<([^<>]*)>\s*$", re.IGNORECASE | re.MULTILINE
)
BOT_SUFFIX = "[bot]"


@dataclass(frozen=True)
class Person:
    name: str
    email: str

    def key(self) -> tuple[str, str]:
        return (self.name.strip().casefold(), self.email.strip().casefold())

    def __str__(self) -> str:
        return f"{self.name} <{self.email}>"


@dataclass(frozen=True)
class Commit:
    sha: str
    author: Person
    committer: Person
    subject: str
    body: str


def git(*args: str) -> str:
    result = subprocess.run(["git", *args], check=True, capture_output=True, text=True)

    return result.stdout


def fetch_base(base_branch: str) -> None:
    """Refresh origin/<base_branch>, which may have moved since the checkout."""
    refspec = f"+refs/heads/{base_branch}:refs/remotes/origin/{base_branch}"
    git("fetch", "--no-tags", "origin", refspec)


def merge_base(base_branch: str, head_sha: str) -> str:
    return git("merge-base", f"origin/{base_branch}", head_sha).strip()


def list_commits(start: str, head_sha: str) -> list[Commit]:
    fields = ["%H", "%an", "%ae", "%cn", "%ce", "%s", "%B"]
    log_format = FIELD_SEP.join(fields) + RECORD_SEP
    out = git("log", "--no-merges", f"--format={log_format}", f"{start}..{head_sha}")
    commits = []

    for record in out.split(RECORD_SEP):
        if not record.strip():
            continue
        sha, an, ae, cn, ce, subject, body = record.strip("\n").split(FIELD_SEP)
        commits.append(Commit(sha, Person(an, ae), Person(cn, ce), subject, body))

    return commits


def find_signoffs(body: str) -> list[Person]:
    return [Person(name, email) for name, email in SIGNOFF_LINE.findall(body)]


def is_signed(commit: Commit) -> bool:
    accepted = {commit.author.key(), commit.committer.key()}

    return any(signoff.key() in accepted for signoff in find_signoffs(commit.body))


def report_commit(commit: Commit) -> bool:
    """Print the commit's verdict line and return True when it passes."""
    short = commit.sha[:7]

    if commit.author.name.endswith(BOT_SUFFIX):
        print(f"  skip  {short}  {commit.subject}  (bot author: {commit.author.name})")

        return True

    if is_signed(commit):
        print(f"  ok    {short}  {commit.subject}")

        return True

    print(f"  MISS  {short}  {commit.subject}")
    print(f"        expected: Signed-off-by: {commit.author}")
    found = find_signoffs(commit.body)
    print(
        f"        found:    {', '.join(str(s) for s in found) if found else '(no Signed-off-by lines)'}"
    )

    return False


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument(
        "--base-branch",
        default=os.environ.get("BASE_BRANCH"),
        help="PR base branch name, e.g. main",
    )
    parser.add_argument(
        "--head-sha", default=os.environ.get("HEAD_SHA"), help="PR head commit"
    )
    args = parser.parse_args()

    if not args.base_branch or not args.head_sha:
        parser.error(
            "--base-branch and --head-sha (or BASE_BRANCH and HEAD_SHA) are required"
        )

    return args


def main() -> int:
    args = parse_args()
    fetch_base(args.base_branch)
    start = merge_base(args.base_branch, args.head_sha)
    commits = list_commits(start, args.head_sha)

    if not commits:
        print("No new commits in PR; nothing to check.")

        return 0

    verdicts = [report_commit(commit) for commit in commits]
    missing = verdicts.count(False)

    if missing:
        print()
        print(
            f"::error::{missing} commit(s) missing a matching Signed-off-by. "
            "Run `git commit --amend -s` on each, or `git rebase --signoff` for a range, "
            "then force-push."
        )

        return 1

    print()
    print("All commits signed off.")

    return 0


if __name__ == "__main__":
    sys.exit(main())
