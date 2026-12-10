#!/usr/bin/env bash
# Rebuilds the editor's filesystem cache so stale entries, such as a scene with no UID, are re-read.
# Dry run by default, --apply deletes the cache and re-imports, --check lists stale UID entries.

set -eu

mode=dry-run

if [ "$#" -gt 1 ]; then
	echo "usage: rebuild_godot_cache.sh [--apply | --check]" >&2

	exit 2
fi

case "${1:-}" in
	"") ;;
	--apply) mode=apply ;;
	--check) mode=check ;;
	*)
		echo "usage: rebuild_godot_cache.sh [--apply | --check]" >&2

		exit 2
		;;
esac

root=$(pwd -P)

if [ ! -f "$root/project.godot" ]; then
	echo "rebuild-godot-cache: refused, no project.godot in $root, run it from the project root" >&2

	exit 1
fi

editor_directory="$root/.godot/editor"

if [ -L "$root/.godot" ] || [ -L "$editor_directory" ] || [ ! -d "$editor_directory" ]; then
	echo "rebuild-godot-cache: refused, $editor_directory is not a real directory" >&2

	exit 1
fi

# An editor on this project rewrites the cache from memory when it exits.
if [ "$mode" = apply ]; then
	while read -r process_id command_line; do
		binary=${command_line%% *}

		case "${binary##*/}" in
			[Gg]odot*) ;;
			*) continue ;;
		esac
		working_directory=$(readlink -f "/proc/$process_id/cwd" 2> /dev/null || true)
		read -ra words <<< "$command_line"
		candidates=("$working_directory")
		previous=

		for word in "${words[@]}"; do
			project_argument=

			case "$word" in
				--path=*) project_argument=${word#--path=} ;;
				*/project.godot | project.godot) project_argument=$(dirname -- "$word") ;;
				*) [ "$previous" = --path ] && project_argument=$word ;;
			esac
			previous=$word

			[ -n "$project_argument" ] || continue

			case "$project_argument" in
				/*) ;;
				*) project_argument="$working_directory/$project_argument" ;;
			esac
			candidates+=("$(readlink -f -- "$project_argument" 2> /dev/null || true)")
		done

		for candidate in "${candidates[@]}"; do
			case "$candidate" in
				"$root" | "$root"/*)
					echo "rebuild-godot-cache: refused, a Godot process (process $process_id) has this project open, quit it first" >&2

					exit 1
					;;
			esac
		done
	done < <(ps -axo 'pid=,args=' 2> /dev/null || true)
fi

if [ "$mode" = apply ] && ! command -v godot > /dev/null 2>&1; then
	echo "rebuild-godot-cache: refused, godot is not on PATH to rebuild the cache after deleting it" >&2

	exit 1
fi

cache_files=()

for candidate in "$editor_directory"/filesystem_cache*; do
	[[ "${candidate##*/}" =~ ^filesystem_cache[0-9]+$ ]] || continue
	{ [ -f "$candidate" ] && [ ! -L "$candidate" ]; } || continue
	cache_files+=("$candidate")
done

if [ "${#cache_files[@]}" -eq 0 ]; then
	echo "rebuild-godot-cache: no filesystem cache in $editor_directory"
fi

# The cache line format read here was verified against Godot 4.7.2.
if [ "$mode" = check ]; then
	stale=0

	for cache_file in ${cache_files[@]+"${cache_files[@]}"}; do
		while IFS= read -r entry; do
			[ -n "$entry" ] || continue
			stale=1
			echo "stale: $entry has uid -1 in the cache but a uid= in its header"
		done < <(awk -F '::' -v root="$root" '
			/^::res:\/\// { directory = substr($2, 7); next }
			$3 == "-1" && ($1 ~ /\.(tscn|tres)$/) {
				path = root "/" directory $1
				if ((getline header < path) > 0 && header ~ /uid="uid:\/\//) print directory $1
				close(path)
			}
		' "$cache_file")
	done

	[ "$stale" -eq 1 ] || echo "rebuild-godot-cache: no stale UID entries found"

	exit 0
fi

for cache_file in ${cache_files[@]+"${cache_files[@]}"}; do
	if [ "$mode" = apply ]; then
		rm -- "$cache_file"
		echo "deleted: $cache_file"
	else
		echo "would delete: $cache_file"
	fi
done

if [ "$mode" != apply ]; then
	echo "rebuild-godot-cache: dry run, pass --apply to delete and re-import"

	exit 0
fi

limit=()
command -v timeout > /dev/null 2>&1 && limit=(timeout 300)

status=0
output=$(${limit[@]+"${limit[@]}"} godot --headless --path "$root" --import 2>&1) || status=$?

if [ "$status" -eq 124 ]; then
	echo "rebuild-godot-cache: the import timed out after 300 seconds" >&2

	exit 1
fi

if [ "$status" -ne 0 ]; then
	printf '%s\n' "$output" | tail -20 >&2
	echo "rebuild-godot-cache: godot --import failed with status $status" >&2

	exit 1
fi

echo "rebuild-godot-cache: cache rebuilt, reopen the editor"
