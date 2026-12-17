#!/usr/bin/env python3
"""Fail when an installed lint tool's version differs from the one requirements-lint.txt pins for CI."""

import re
import shutil
import subprocess
import sys
from pathlib import Path

PINS_FILE = Path(__file__).resolve().parents[1] / "requirements-lint.txt"
PIN_LINE = re.compile(r"^([A-Za-z0-9_.-]+)==(\S+)$")
VERSION_NUMBER = re.compile(r"\d+(?:\.\d+)+\S*")

VERSION_TIMEOUT_SECONDS = 10
INSTALL_HINT = "pip install --user -r requirements-lint.txt"
PACKAGE_COMMAND_OVERRIDES = {"gdtoolkit": "gdlint", "shellcheck-py": "shellcheck"}


def read_pins(path):
    pins = {}

    for line in path.read_text(encoding="utf-8").splitlines():
        found = PIN_LINE.match(line.strip())

        if found:
            pins[found.group(1)] = found.group(2)

    return pins


def installed_version(command):
    try:
        result = subprocess.run(
            [command, "--version"],
            capture_output=True,
            text=True,
            check=False,
            timeout=VERSION_TIMEOUT_SECONDS,
        )
    except (OSError, subprocess.TimeoutExpired):
        return None

    found = VERSION_NUMBER.search(result.stdout + result.stderr)

    return found.group(0).split("+")[0] if found else None


def versions_match(installed, pinned):
    # shellcheck-py adds a packaging revision (0.11.0.1) to the binary's own version (0.11.0).
    return installed == pinned or pinned.startswith(installed + ".")


def mismatch_message(package, command, installed, pinned):
    return (
        f"{command}: installed {installed or 'an unreadable version'}, CI pins {pinned}.\n"
        f"  Fix: install {package}=={pinned}, as CI does with: {INSTALL_HINT}"
    )


def missing_message(package, command, pinned):
    return (
        f"{command}: not installed, CI pins {pinned}.\n"
        f"  Fix: install {package}=={pinned}, as CI does with: {INSTALL_HINT}"
    )


def find_mismatches(pins):
    mismatches = []

    for package, pinned in pins.items():
        command = PACKAGE_COMMAND_OVERRIDES.get(package, package)

        if shutil.which(command) is None:
            mismatches.append(missing_message(package, command, pinned))
            continue

        installed = installed_version(command)

        if installed is None or not versions_match(installed, pinned):
            mismatches.append(mismatch_message(package, command, installed, pinned))

    return mismatches


def main():
    mismatches = find_mismatches(read_pins(PINS_FILE))

    for message in mismatches:
        print(message, file=sys.stderr)

    return 1 if mismatches else 0


if __name__ == "__main__":
    sys.exit(main())
