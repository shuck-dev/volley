#!/usr/bin/env bash
# Proves the fix in a container with no network, which holds only a private copy of the checkout, the patch and Godot.
# Model-written code runs here, and on the runner itself it could reach the token that writes the Actions cache.

set -euo pipefail

fix_directory="${1:?usage: sandbox.sh <folder holding run.json and fix.patch> <verdict file>}"
verdict_file="${2:?usage: sandbox.sh <folder holding run.json and fix.patch> <verdict file>}"
image="python:3.13-bookworm@sha256:13fd93ea124518ab0c504b2eabd13e11d22706a958c82c0091b0399f22c2f82f"
sandbox="$RUNNER_TEMP/sandbox"
container="bug-bot-proof"
command_marker=$(python3 -c "import secrets; print(secrets.token_hex(16))")

mkdir -p "$sandbox/home" "$(dirname "$verdict_file")"
cp -R "$GITHUB_WORKSPACE" "$sandbox/game"
cp -R "$fix_directory" "$sandbox/fix"
docker pull --quiet "$image"

# Nothing the tests print may act as a workflow command.
echo "::stop-commands::${command_marker}"
status=0
# A fix that hangs the suite is not proven, so it runs out of time here and not at the job's limit.
timeout --kill-after=30s 15m \
	docker run --rm --init --name "$container" --network none --cap-drop ALL --security-opt no-new-privileges --pids-limit 512 --memory 6g \
	--user "$(id -u):$(id -g)" --env HOME=/sandbox/home \
	--mount "type=bind,source=$sandbox,target=/sandbox" \
	--mount "type=bind,source=$(command -v godot),target=/usr/local/bin/godot,readonly" \
	"$image" python3 /sandbox/game/.github/bug-bot/scripts/fixing/prove_fix.py \
	/sandbox/game /sandbox/fix/run.json /sandbox/fix/fix.patch /sandbox/verdict.txt || status=$?

# The time limit can end the client alone, and code still running could swap the verdict while it is read.
docker rm --force "$container" > /dev/null 2>&1 || true
echo "::${command_marker}::"

if docker container inspect "$container" > /dev/null 2>&1; then
	echo "::error::The container is still running, so its verdict cannot be trusted."

	exit 1
fi

# Docker keeps these for its own failures, which say nothing about the fix.
if [[ "$status" -ge 125 && "$status" -le 127 ]]; then
	echo "::error::The container could not start (status $status)."

	exit 1
fi

# A link left in place of the verdict could point at a file on the runner.
if [[ -f "$sandbox/verdict.txt" && ! -L "$sandbox/verdict.txt" ]]; then
	head -c 4000 "$sandbox/verdict.txt" > "$verdict_file"
else
	echo "Not proven. The run left no verdict, so the patch did not apply or the suite never finished." > "$verdict_file"
fi

# Indented text is a code block that nothing inside it can close.
{
	printf '## Proof\n\n'
	sed 's/^/    /' "$verdict_file"
} >> "$GITHUB_STEP_SUMMARY"

if [[ "$status" -eq 0 ]]; then
	echo "proven=true" >> "$GITHUB_OUTPUT"
else
	echo "proven=false" >> "$GITHUB_OUTPUT"
fi
