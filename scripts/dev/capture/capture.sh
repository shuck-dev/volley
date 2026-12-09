#!/usr/bin/env bash
# Captures UI scenarios under Xvfb at one or more sizes, optionally against a git ref for comparison.

set -euo pipefail

project_directory=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)
output_directory="$project_directory/build/layout-capture"
scenarios="fresh,full_bar,best_tag,autoplay_tag,shop_open"
sizes=()
overlay_flag=()
query_flags=()
comparison_reference=""
scratch_directory=$(mktemp -d)
comparison_worktree=""

usage() {
	echo "usage: capture.sh [--out DIR] [--scenarios a,b] [--size WxH]... [--overlay] [--query SELECTOR]... [--compare GIT_REF]"
}

cleanup() {
	if [ -n "$comparison_worktree" ]; then
		git -C "$project_directory" worktree remove --force "$comparison_worktree" || true
	fi

	rm -rf "$scratch_directory"
}

trap cleanup EXIT

while [ $# -gt 0 ]; do
	case "$1" in
	--out | --scenarios | --size | --query | --compare)
		[ $# -ge 2 ] || { usage >&2; exit 2; }
		;;
	esac

	case "$1" in
	--out) output_directory=$(realpath -m "$2"); shift 2 ;;
	--scenarios) scenarios="$2"; shift 2 ;;
	--size) sizes+=("$2"); shift 2 ;;
	--overlay) overlay_flag=(--overlay); shift ;;
	--query) query_flags+=(--query "$2"); shift 2 ;;
	--compare) comparison_reference="$2"; shift 2 ;;
	-h | --help) usage; exit 0 ;;
	*) usage >&2; exit 2 ;;
	esac
done

IFS=, read -ra scenario_list <<<"$scenarios"

if [ ${#sizes[@]} -eq 0 ]; then
	sizes=(1920x1080)
fi

# One process per scenario and size, so autoload state never leaks between captures.
capture_tree() {
	local tree=$1 destination=$2 size scenario data_home

	for size in "${sizes[@]}"; do
		for scenario in "${scenario_list[@]}"; do
			data_home=$(mktemp -d -p "$scratch_directory")

			XDG_DATA_HOME=$data_home xvfb-run -a -s "-screen 0 ${size}x24" \
				godot --display-driver x11 --rendering-driver opengl3 --audio-driver Dummy \
				--resolution "$size" --path "$tree" \
				-s res://scripts/dev/capture/capture.gd -- \
				--out "$destination" --scenarios "$scenario" ${overlay_flag[@]+"${overlay_flag[@]}"} \
				${query_flags[@]+"${query_flags[@]}"}
		done
	done
}

# A headless import refreshes the class cache that LayoutProbe and LayoutOverlay load through.
import_tree() {
	XDG_DATA_HOME=$(mktemp -d -p "$scratch_directory") \
		godot --headless --path "$1" --import >/dev/null 2>&1 || true
}

prepare_comparison_worktree() {
	comparison_worktree="$scratch_directory/ref"

	git -C "$project_directory" worktree add --detach "$comparison_worktree" "$comparison_reference"

	# The ref may predate the capture tools, so lend it this tree's copy.
	mkdir -p "$comparison_worktree/scripts/dev"
	cp -r "$project_directory/scripts/dev/capture" "$project_directory/scripts/dev/layout" \
		"$comparison_worktree/scripts/dev/"

	if [ -d "$project_directory/.godot" ]; then
		cp -r "$project_directory/.godot" "$comparison_worktree/.godot"
	fi

	import_tree "$comparison_worktree"
}

side_by_side() {
	local before_image after_image relative target

	while IFS= read -r after_image; do
		relative=${after_image#"$output_directory/after/"}
		before_image="$output_directory/before/$relative"
		target="$output_directory/compare/$relative"

		if [ ! -f "$before_image" ]; then
			echo "no before image for $relative, skipped" >&2
			continue
		fi

		mkdir -p "$(dirname "$target")"

		magick -background '#202020' -fill white -pointsize 22 -gravity north \
			\( "$before_image" -splice 0x34 -annotate +0+6 "before: $comparison_reference" \) \
			\( "$after_image" -splice 0x34 -annotate +0+6 "after: working tree" \) \
			+append "$target"
	done < <(find "$output_directory/after" -name '*.png' | sort)
}

import_tree "$project_directory"

if [ -z "$comparison_reference" ]; then
	capture_tree "$project_directory" "$output_directory"
	echo "captures written to $output_directory"

	exit 0
fi

rm -rf "$output_directory/before" "$output_directory/after" "$output_directory/compare"

prepare_comparison_worktree
capture_tree "$comparison_worktree" "$output_directory/before"
capture_tree "$project_directory" "$output_directory/after"
side_by_side
echo "comparison written to $output_directory/compare"
