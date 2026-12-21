"""Parse and clean the version strings pins and upstream releases use."""

import re

# Only stable versions match, like "v9.7.1", "4.8-stable" and "15.32.0".
VERSION_PATTERN = re.compile(
    r"^v?([0-9]+)\.([0-9]+)(?:\.([0-9]+))?(?:-stable)?$", re.ASCII
)


def parse_version(text: str) -> tuple[int, int, int]:
    match = VERSION_PATTERN.match(text.strip())

    if not match:
        raise ValueError(f"not a stable version: {text!r}")

    major, minor, patch = match.groups(default="0")

    return int(major), int(minor), int(patch)


def clean_version(text: str) -> str:
    return text.strip().removeprefix("v").removesuffix("-stable")
