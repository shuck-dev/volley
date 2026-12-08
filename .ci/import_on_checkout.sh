#!/usr/bin/env bash
# Re-imports the Godot project after a branch switch so the class and UID caches match the new tree.
# The post-checkout hook passes git's three arguments, and SKIP_GODOT_IMPORT=1 opts out.

set -eu

previous_head=${1:-}
new_head=${2:-}
is_branch_checkout=${3:-}

[ "$is_branch_checkout" = 1 ] || exit 0
[ "$previous_head" != "$new_head" ] || exit 0
[ -z "${SKIP_GODOT_IMPORT:-}" ] || exit 0
command -v godot > /dev/null 2>&1 || exit 0
[ -f project.godot ] || exit 0

root=$(pwd -P)

# Another Godot on this project would race ours over .godot, and the editor reimports on focus anyway.
for pid in $(pgrep -x godot || true); do
	cwd=$(readlink "/proc/$pid/cwd" 2> /dev/null || true)
	args=$(tr '\0' ' ' < "/proc/$pid/cmdline" 2> /dev/null || true)
	case "$cwd $args" in
		"$root "* | *"$root"*)
			echo "import-on-checkout: skipped, Godot (pid $pid) has this project open"
			exit 0
			;;
	esac
done

if ! output=$(godot --headless --path "$root" --import 2>&1); then
	printf '%s\n' "$output" | tail -20
	echo "import-on-checkout: godot --import failed" >&2
	exit 1
fi
echo "import-on-checkout: re-imported the project"
