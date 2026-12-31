#!/usr/bin/env python3
"""Open a draft pull request holding a proven patch without its proof test. A dry run only shows what it would open.
Usage: open_pull_request.py <pick.json> <fix run.json> <patch file>, run from a clean checkout. It never runs the patch's code."""

import base64
import json
import os
import re
import secrets
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "scripts"))

from bot_review import mask_in_log, mint_installation_token
from patch import git, refusal_reasons, split_paths
from run_record import fenced
from secret_check import CANARY, holds_secret
from stages import PROOF_TEST
from sync_bot_approved_label import GithubError, github_api

BOT_NAME = "volley-bug-bot[bot]"
BOT_EMAIL = "371201089+volley-bug-bot[bot]@users.noreply.github.com"
BASE_BRANCH = "main"
# The GitHub login asked to review each pull request the bot opens.
REVIEWER = "J-Melon"
TITLE_PREFIX = "fix: "
# The limit the pr skill sets on a title, counted without the issue number.
TITLE_LIMIT = 50
SLUG_WORDS = 5
# The limit the pr skill sets on a whole description.
BODY_LIMIT = 800
# The pr skill's count of bullets.
BULLET_LIMIT = 5
# A longer sentence is left out whole, so none is ever cut.
SENTENCE_LIMIT = 150
PLAIN_HEADLINE = "Fixed the bug that the linked issue reports."
# GitHub links nothing in backticks, and with no digit Linear can read no identifier there.
CODE_NAME = r"`[A-Za-z_][A-Za-z_.]*(?:\(\))?`"
# No mention, link or markup fits, and a full stop inside a word could make a web address.
PLAIN_SENTENCE = re.compile(rf"[A-Z](?:[A-Za-z ,'-]|\.(?= |$)|{CODE_NAME})*(?<=\.)")
# Letters and plain punctuation, so a title holds no mention or markup.
# A digit could name another issue, as in GH-12.
PLAIN_CHANGE = re.compile(r"[a-z][A-Za-z ,.'-]*[A-Za-z]")
# Git's modes for a symbolic link and a submodule, either of which reaches outside the listed paths.
LINK_MODES = ("120000", "160000")
# Godot's alphabet for a uid, which leaves out z and 9.
UID_ALPHABET = "abcdefghijklmnopqrstuvwxy012345678"
UID_BITS = 62


def slug(text):
    """Join the text's first words without its digits, as Linear links a branch holding an issue's identifier."""

    return "-".join(re.findall(r"[a-z]+", text.lower())[:SLUG_WORDS])


def branch_name(pick):
    return f"bug/{pick['github_issue']}-{slug(pick['title'])}"


def commit_subject(pick, change):
    """Return the model's wording of the change when it is plain and short, or the issue's own title."""

    subject = f"{TITLE_PREFIX}{change}"

    if PLAIN_CHANGE.fullmatch(change) and len(subject) <= TITLE_LIMIT:
        return subject

    plain_title = " ".join(re.findall(r"[a-z0-9]+", pick["title"].lower()))

    return f"{TITLE_PREFIX}{plain_title}"[:TITLE_LIMIT].rstrip()


def is_publishable(sentence):
    """Return whether the model's sentence is safe to publish as prose and short enough to keep whole."""

    return (
        isinstance(sentence, str)
        and len(sentence) <= SENTENCE_LIMIT
        and PLAIN_SENTENCE.fullmatch(sentence) is not None
    )


def lay_out_body(pick, headline, bullets, run_url):
    notes = f"<ins>Notes</ins>\n- The [bug bot]({run_url}) wrote this fix and proved it with a test kept in that run."
    listed = "\n".join(f"- {bullet}" for bullet in bullets)
    parts = [headline, listed, notes, f"Closes #{pick['github_issue']}."]

    return "\n\n".join(filter(None, parts)) + "\n"


def pull_request_body(pick, headline, bullets, run_url):
    """Return the description, with a plain headline and no bullets when the model's headline cannot be used.

    A bullet that cannot be used, or does not fit the limit, is left out."""

    if not is_publishable(headline):
        return lay_out_body(pick, PLAIN_HEADLINE, [], run_url)

    kept = []

    for bullet in filter(is_publishable, bullets if isinstance(bullets, list) else []):
        if len(kept) < BULLET_LIMIT and len(lay_out_body(pick, headline, [*kept, bullet], run_url)) <= BODY_LIMIT:
            kept.append(bullet)

    return lay_out_body(pick, headline, kept, run_url)


def new_uid():
    value = secrets.randbits(UID_BITS)
    text = ""

    while value:
        value, digit = divmod(value, len(UID_ALPHABET))
        text = UID_ALPHABET[digit] + text

    return f"uid://{text}"


def write_missing_uids(added_paths):
    """Give each new script the uid file Godot would write, as running Godot here would run the patch's code."""

    for path in added_paths:
        uid_file = Path(f"{path}.uid")

        if path.endswith(".gd") and not uid_file.exists():
            uid_file.write_text(f"{new_uid()}\n")
            git("add", "--", str(uid_file))


def staged_modes():
    """Return each staged path's new mode, with both ends of a rename listed as files of their own."""

    fields = split_paths(git("diff", "--cached", "--raw", "--no-renames", "-z"))

    return {path: entry.split()[1] for entry, path in zip(fields[::2], fields[1::2], strict=True)}


def apply_fix(patch_file):
    """Check again what the patch really changes, then stage it without its proof test."""

    # In the index alone first, as a file on disk could be one that Python loads before the check is over.
    git("apply", "--cached", str(patch_file))
    modes = staged_modes()
    reasons = refusal_reasons(modes, patch_file.read_text())

    if any(mode in LINK_MODES for mode in modes.values()):
        reasons.append("it holds a link")

    if reasons:
        raise RuntimeError(f"the patch was refused: {', and '.join(reasons)}")

    git("reset", "--quiet")
    git("apply", "--index", str(patch_file))
    git("rm", "--force", "--quiet", "--ignore-unmatch", "--", PROOF_TEST, f"{PROOF_TEST}.uid")
    write_missing_uids(split_paths(git("diff", "--cached", "--name-only", "--diff-filter=A", "-z")))


def commit_fix(branch, subject):
    git("switch", "--create", branch)
    git("-c", f"user.name={BOT_NAME}", "-c", f"user.email={BOT_EMAIL}", "commit", "--quiet", "--signoff", "--message", subject)


def push_environment(token):
    """Return the environment that signs git in to GitHub, which keeps the token off the command line."""

    credentials = base64.b64encode(f"x-access-token:{token}".encode()).decode()
    mask_in_log(credentials)

    return {
        **os.environ,
        "GIT_CONFIG_COUNT": "1",
        "GIT_CONFIG_KEY_0": "http.https://github.com/.extraheader",
        "GIT_CONFIG_VALUE_0": f"AUTHORIZATION: basic {credentials}",
        # A fix holds no art, and the bot has no key to the store that Git LFS would upload the repository's art to.
        "GIT_LFS_SKIP_PUSH": "1",
    }


def push(token, repository, branch):
    subprocess.run(
        ["git", "push", f"https://github.com/{repository}.git", f"HEAD:refs/heads/{branch}"],
        check=True,
        env=push_environment(token),
    )


def open_address(token, repository, branch):
    """Return the address of the branch's open pull request, or None when it has none."""

    owner = repository.split("/")[0]
    found = github_api(token, f"repos/{repository}/pulls?state=open&head={owner}:{branch}")

    return found[0]["html_url"] if found else None


def is_left_by_bot(token, repository, branch):
    """Return whether the branch exists and ends on the bot's own commit, so a person's branch is never replaced."""

    matches = github_api(token, f"repos/{repository}/git/matching-refs/heads/{branch}")
    commits = [match["object"]["sha"] for match in matches if match["ref"] == f"refs/heads/{branch}"]

    if not commits:
        return False

    commit = github_api(token, f"repos/{repository}/commits/{commits[0]}")["commit"]

    # A person who reworks the bot's commit becomes its committer and leaves the bot as its author.
    return {commit["author"]["email"], commit["committer"]["email"]} == {BOT_EMAIL}


def delete_branch(token, repository, branch):
    """Delete a branch the bot pushed. A failure only prints, so the error around it is the one reported."""

    completed = subprocess.run(
        ["git", "push", f"https://github.com/{repository}.git", "--delete", f"refs/heads/{branch}"],
        check=False,
        env=push_environment(token),
    )

    if completed.returncode != 0:
        print(f"::error::Could not delete the branch {branch}, so a person needs to.")


def open_draft(token, repository, branch, title, body):
    """Open the draft pull request and return its address."""

    created = github_api(
        token, "--method", "POST", f"repos/{repository}/pulls",
        "-f", f"title={title}", "-f", f"head={branch}", "-f", f"base={BASE_BRANCH}", "-f", f"body={body}", "-F", "draft=true",
    )

    return created["html_url"]


def request_review(token, repository, address):
    """Ask the reviewer to look at the pull request. Asking twice is harmless, and a failure only prints."""

    number = address.rsplit("/", 1)[-1]

    try:
        github_api(
            token, "--method", "POST", f"repos/{repository}/pulls/{number}/requested_reviewers",
            "-f", f"reviewers[]={REVIEWER}",
        )
    except (GithubError, OSError, ValueError) as error:
        reason = " ".join(str(error).split())
        print(f"::warning::Could not ask {REVIEWER} to review {address}: {reason}")


def push_and_open(token, repository, branch, title, body):
    """Push the fix and open its draft, leaving no branch behind when the draft does not open."""

    if is_left_by_bot(token, repository, branch):
        delete_branch(token, repository, branch)

    push(token, repository, branch)

    try:
        return open_draft(token, repository, branch, title, body)
    except Exception:
        delete_branch(token, repository, branch)
        raise


def publish(app_id, app_key, repository, branch, title, body):
    token = mint_installation_token(app_id, app_key, repository)
    mask_in_log(token)
    # A run that broke after its pull request opened has already published this bug's fix.
    address = open_address(token, repository, branch) or push_and_open(token, repository, branch, title, body)
    request_review(token, repository, address)

    return address


def main():
    # Taken out of the environment first, so no git command started here inherits the key.
    app_id = os.environ.pop("APP_ID", "")
    app_key = os.environ.pop("APP_KEY", "")
    pick = json.loads(Path(sys.argv[1]).read_text())
    output = json.loads(Path(sys.argv[2]).read_text())["structured_output"]
    dry_run = os.environ["DRY_RUN"] == "true"

    branch = branch_name(pick)
    subject = commit_subject(pick, output["change"])
    title = f"{subject} #{pick['github_issue']}"
    body = pull_request_body(pick, output.get("headline"), output.get("bullets"), os.environ["RUN_URL"])

    # The model's whole answer counts, so a secret in a sentence the body leaves out still stops the run.
    if holds_secret(f"{branch}\n{title}\n{body}\n{json.dumps(output)}", CANARY):
        raise RuntimeError("the pull request's text holds something that looks like a secret")

    apply_fix(Path(sys.argv[3]).resolve())
    commit_fix(branch, subject)

    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:

        if dry_run:
            files = git("show", "--stat", "--format=", "HEAD")
            shown = f"{branch}\n{title}\n\n{body}\n{files}"
            summary.write(f"## Pull request\n\nDry run: nothing was pushed. A real run would open this draft:\n\n{fenced(shown)}\n")

            return 0

        address = publish(app_id, app_key, os.environ["GITHUB_REPOSITORY"], branch, title, body)
        summary.write(f"## Pull request\n\nOpened a draft: {address}\n")

    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write(f"address={address}\n")

    return 0


if __name__ == "__main__":
    sys.exit(main())
