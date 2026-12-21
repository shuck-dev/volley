"""Read the latest versions and activity of a pinned project from GitHub and itch.io."""

import urllib.request

from versions.github_cli import gh
from versions.version_text import VERSION_PATTERN, parse_version

BUTLER_LATEST_URL = "https://broth.itch.zone/butler/linux-amd64/LATEST"
REQUEST_TIMEOUT_SECONDS = 30


def latest_release(repository: str) -> str:
    return gh("api", f"repos/{repository}/releases/latest", "--jq", ".tag_name").strip()


def latest_tag(repository: str) -> str:
    """Tags lead the 'latest release' for GUT and gdfxr has no releases, so read the tags."""
    names = gh(
        "api", "--paginate", f"repos/{repository}/tags", "--jq", ".[].name"
    ).split()
    stable = [name for name in names if VERSION_PATTERN.match(name)]

    if not stable:
        raise RuntimeError(f"{repository} has no stable tag")

    return max(stable, key=parse_version)


def latest_butler() -> str:
    with urllib.request.urlopen(
        BUTLER_LATEST_URL, timeout=REQUEST_TIMEOUT_SECONDS
    ) as response:
        return response.read().decode().strip()


def default_branch(repository: str) -> str:
    return gh("api", f"repos/{repository}", "--jq", ".default_branch").strip()


def branch_names(repository: str) -> list[str]:
    return gh(
        "api", "--paginate", f"repos/{repository}/branches", "--jq", ".[].name"
    ).split()


def commits_since(repository: str, tag: str, branch: str) -> int:
    count = gh(
        "api", f"repos/{repository}/compare/{tag}...{branch}", "--jq", ".ahead_by"
    )

    return int(count)


def head_commit_date(repository: str, branch: str) -> str:
    return gh(
        "api", f"repos/{repository}/commits/{branch}", "--jq", ".commit.committer.date"
    ).strip()


def readme_text(repository: str) -> str:
    return gh(
        "api", f"repos/{repository}/readme", "-H", "Accept: application/vnd.github.raw"
    )
