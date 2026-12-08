#!/usr/bin/env bash
# Re-imports the Godot project after a branch switch so its caches match the new tree.
# SKIP_GODOT_IMPORT=1 opts out, and no outcome here may fail the checkout.

set -eu

# Git returns a post-checkout hook's status as the checkout's own.
trap 'exit 0' EXIT

previous_head=${1:-}
new_head=${2:-}
is_branch_checkout=${3:-}

[ "$is_branch_checkout" = 1 ] || exit 0
[ "$previous_head" != "$new_head" ] || exit 0
[ "${SKIP_GODOT_IMPORT:-}" != 1 ] || exit 0
command -v godot > /dev/null 2>&1 || exit 0
[ -f project.godot ] || exit 0

root=$(pwd -P)

# A second Godot on this project would race ours over .godot, whichever way it was launched.
while read -r process_id command_line; do
	binary=${command_line%% *}

	case "${binary##*/}" in
		[Gg]odot*) ;;
		*) continue ;;
	esac
	working_directory=$(readlink "/proc/$process_id/cwd" 2> /dev/null || true)

	case "$working_directory|$command_line " in
		"$root|"* | *" $root "* | *" $root/"*)
			echo "import-on-checkout: skipped, a Godot process (process $process_id) has this project open"

			exit 0
			;;
	esac
done < <(ps -axo 'pid=,args=' 2> /dev/null || true)

# A hung Godot must not hang every branch switch.
limit=()
command -v timeout > /dev/null 2>&1 && limit=(timeout 300)

status=0
output=$(${limit[@]+"${limit[@]}"} godot --headless --path "$root" --import 2>&1) || status=$?

if [ "$status" -eq 124 ]; then
	echo "import-on-checkout: the import timed out after 300 seconds, the class cache may be stale" >&2

	exit 0
fi

if [ "$status" -ne 0 ]; then
	printf '%s\n' "$output" | tail -20 >&2
	echo "import-on-checkout: godot --import failed, the class cache may be stale" >&2

	exit 0
fi

echo "import-on-checkout: re-imported the project"
