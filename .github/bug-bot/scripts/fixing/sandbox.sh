#!/usr/bin/env bash
# Runs the replay as a user with no sudo and an empty environment, on a private copy of the checkout.
# The runner's own user could read the cache token from memory, and model-written code runs here.

set -euo pipefail

fix_directory="${1:?usage: sandbox.sh <folder holding run.json and fix.patch>}"
sandbox_user="bug-bot-replay"
sandbox_home="/home/${sandbox_user}"
command_marker=$(python3 -c "import secrets; print(secrets.token_hex(16))")

sudo useradd --create-home "$sandbox_user"
sudo cp -r "$GITHUB_WORKSPACE" "${sandbox_home}/game"
sudo cp -r "$fix_directory" "${sandbox_home}/fix"
sudo chown -R "${sandbox_user}:${sandbox_user}" "$sandbox_home"

as_sandbox_user() {
	sudo -u "$sandbox_user" env -i HOME="$sandbox_home" PATH=/usr/local/bin:/usr/bin:/bin "$@"
}

if as_sandbox_user sudo -n true 2>/dev/null; then
	echo "::error::The replay user has sudo, so the replay would not be contained."

	exit 1
fi

# Nothing the tests print may act as a workflow command.
echo "::stop-commands::${command_marker}"
status=0
as_sandbox_user python3 "${sandbox_home}/game/.github/bug-bot/scripts/fixing/replay.py" \
	"${sandbox_home}/game" "${sandbox_home}/fix/run.json" "${sandbox_home}/fix/fix.patch" "${sandbox_home}/verdict.md" || status=$?
echo "::${command_marker}::"

sudo pkill -KILL -u "$sandbox_user" || true
# The sandbox user reads its own file, so a link left in its place reaches nothing more.
as_sandbox_user head -c 4000 "${sandbox_home}/verdict.md" >> "$GITHUB_STEP_SUMMARY"

exit "$status"
