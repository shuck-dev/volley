"""Turn the agent's edits into a patch without running git or a lint tool where the agent can write.
A folder it made could hold settings that make such a tool run its commands,
so its game files are copied out first."""

import os
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from secret_check import clean_environment
from stages import EDITABLE_FOLDERS

# No tool here reads settings or runs commands from a file of these types.
GAME_SUFFIXES = (".gd", ".tres", ".tscn", ".uid")


def is_game_file(path):
    return Path(path).suffix in GAME_SUFFIXES and not any(
        part.startswith(".") for part in Path(path).parts
    )


def run(*command, folder):
    """Run a command in a folder with no secret and no input, and return its output."""

    completed = subprocess.run(
        command,
        check=True,
        cwd=folder,
        stdin=subprocess.DEVNULL,
        capture_output=True,
        text=True,
        # The art stays as pointers, as it does in the prove job's checkout.
        env=clean_environment(GIT_LFS_SKIP_SMUDGE="1"),
    )

    return completed.stdout


def clone_clean(workspace, destination):
    """Copy the workspace's last commit. It reads only the
    repository's own .git folder, which the agent cannot edit."""

    run("git", "clone", "--quiet", str(workspace), str(destination), folder="/")


def editable_entries(root):
    """Return every file and link under the editable folders,
    and each hidden folder as one entry."""

    entries = set()

    for editable in EDITABLE_FOLDERS:
        for parent, folders, files in os.walk(root / editable):
            hidden = [name for name in folders if name.startswith(".")]
            links = [name for name in folders if (Path(parent) / name).is_symlink()]
            folders[:] = [name for name in folders if name not in hidden]
            entries |= {
                (Path(parent) / name).relative_to(root).as_posix()
                for name in (*files, *hidden, *links)
            }

    return entries


def copy_edits(workspace, edited):
    """Bring the clean copy to the state of the workspace,
    and return the changes that are no game file, left out."""

    kept = editable_entries(workspace)
    refused = []

    # Removals go first, as a folder can stand where the agent took a file away.
    for path in editable_entries(edited) - kept:
        (edited / path).unlink()

    for path in sorted(kept):
        source, target = workspace / path, edited / path
        is_plain = source.is_file() and not source.is_symlink()
        content = source.read_bytes() if is_plain else None

        if is_plain and target.is_file() and target.read_bytes() == content:
            continue

        if not is_plain or not is_game_file(path):
            refused.append(path)
            continue

        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(content)

    return refused


def format_scripts(edited):
    """Format each staged script as the commit hook would. One
    that does not parse is left for the proof to refuse."""

    names = run(
        "git",
        "diff",
        "--cached",
        "--name-only",
        "--no-renames",
        "--diff-filter=d",
        "-z",
        folder=edited,
    )
    scripts = [name for name in names.split("\0") if name.endswith(".gd")]

    if scripts:
        subprocess.run(
            ["gdformat", *scripts],
            check=False,
            cwd=edited,
            stdin=subprocess.DEVNULL,
            capture_output=True,
            env=clean_environment(),
        )


def collect_edits(workspace, edited):
    """Return the paths the agent changed,
    their formatted patch, and the changes that are no game file.

    The edited folder is made as a clean copy of the workspace that holds its game files."""

    clone_clean(workspace, edited)
    refused = copy_edits(workspace, edited)
    run("git", "add", "--all", folder=edited)
    format_scripts(edited)
    run("git", "add", "--all", folder=edited)
    names = run("git", "diff", "--cached", "--name-only", "--no-renames", "-z", folder=edited)
    patch_text = run(
        "git",
        "diff",
        "--cached",
        "--binary",
        "--no-renames",
        "--no-ext-diff",
        "--no-textconv",
        folder=edited,
    )

    return [name for name in names.split("\0") if name], patch_text, refused
