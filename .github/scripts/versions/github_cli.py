"""Run the gh command line and raise when it fails."""

import subprocess


def gh(*arguments: str, stdin: str | None = None) -> str:
    result = subprocess.run(
        ["gh", *arguments], input=stdin, capture_output=True, text=True, check=False
    )

    if result.returncode != 0:
        raise RuntimeError(
            f"gh {' '.join(arguments[:2])} failed: {result.stderr.strip()}"
        )

    return result.stdout
