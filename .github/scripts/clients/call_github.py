"""Call `gh api` with the token given and return its parsed answer."""

import json
import os
import subprocess


class GithubError(Exception):
    """A failed `gh api` call. It carries gh's stderr and never the command line."""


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
