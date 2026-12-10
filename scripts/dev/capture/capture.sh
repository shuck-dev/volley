#!/usr/bin/env bash
# Captures UI scenarios under Xvfb at one or more sizes, optionally against a git ref for comparison.

set -euo pipefail

project_directory=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)
output_directory="$project_directory/build/layout-capture"
scenarios="fresh,full_bar,best_tag,autoplay_tag,shop_open"
sizes=()
overlay_flag=()
query_flags=()
frames=1
frame_seconds=0.04
crop=""
crop_arguments=()
zoom=1
comparison_reference=""
scratch_directory=$(mktemp -d)
comparison_worktree=""

usage() {
	echo "usage: capture.sh [--out DIR] [--scenarios a,b] [--size WxH]... [--overlay] [--query SELECTOR]... [--compare GIT_REF]
	             [--frames N] [--frame-seconds S] [--crop x,y,w,h] [--zoom K]"
}

cleanup() {
	if [ -n "$comparison_worktree" ]; then
		git -C "$project_directory" worktree remove --force "$comparison_worktree" || true
	fi

	rm -rf "$scratch_directory"
}

trap cleanup EXIT

while [ $# -gt 0 ]; do
	if [[ "$1" == --* && "$1" != --overlay && $# -lt 2 ]]; then
		usage >&2

		exit 2
	fi

	case "$1" in
	--out) output_directory=$(realpath -m "$2"); shift 2 ;;
	--scenarios) scenarios="$2"; shift 2 ;;
	--size) sizes+=("$2"); shift 2 ;;
	--overlay) overlay_flag=(--overlay); shift ;;
	--query) query_flags+=(--query "$2"); shift 2 ;;
	--compare) comparison_reference="$2"; shift 2 ;;
	--frames) frames="$2"; shift 2 ;;
	--frame-seconds) frame_seconds="$2"; shift 2 ;;
	--crop) crop="$2"; shift 2 ;;
	--zoom) zoom="$2"; shift 2 ;;
	-h | --help) usage; exit 0 ;;
	*) usage >&2; exit 2 ;;
	esac
done

fail() {
	echo "capture: $1" >&2

	exit 2
}

[[ "$frames" =~ ^[1-9][0-9]*$ ]] || fail "--frames needs a whole number of at least 1, got '$frames'"
[[ "$zoom" =~ ^[1-9][0-9]*$ ]] || fail "--zoom needs a positive whole number, got '$zoom'"

if ! [[ "$frame_seconds" =~ ^([0-9]+\.?[0-9]*|\.[0-9]+)$ ]] || ! awk -v s="$frame_seconds" 'BEGIN { exit !(s > 0) }'; then
	fail "--frame-seconds needs a number above 0, got '$frame_seconds'"
fi

if [ -n "$crop" ]; then
	[[ "$crop" =~ ^[0-9]+,[0-9]+,[0-9]+,[0-9]+$ ]] || fail "--crop needs four whole numbers x,y,w,h, got '$crop'"

	IFS=, read -r _ _ crop_width crop_height <<<"$crop"

	if [ "$crop_width" -eq 0 ] || [ "$crop_height" -eq 0 ]; then
		fail "--crop needs a width and height above 0, got '$crop'"
	fi
fi

if [ "$frames" -gt 1 ]; then
	for tool in ffmpeg magick; do
		command -v "$tool" >/dev/null || fail "--frames above 1 needs $tool on the PATH"
	done
fi

IFS=, read -ra scenario_list <<<"$scenarios"

if [ -n "$crop" ]; then
	IFS=, read -r crop_x crop_y crop_width crop_height <<<"$crop"
	crop_arguments=(-crop "${crop_width}x${crop_height}+${crop_x}+${crop_y}" +repage)
fi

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
				${query_flags[@]+"${query_flags[@]}"} \
				--frames "$frames" --frame-seconds "$frame_seconds"
		done
	done
}

# Crops (when asked) and upscales one frame with nearest-neighbour, so a small effect reads.
prepare_frame() {
	magick "$1" ${crop_arguments[@]+"${crop_arguments[@]}"} -filter point -resize "$((zoom * 100))%" "$2"
}

# Turns each scenario's frames into an animation.gif and a labelled contact_sheet.png.
# The runner stamps each frame's measured time in frames/times.txt, and both outputs follow those.
assemble_animations() {
	local frames_directory directory prepared prepared_frame frame row index label duration columns concat_list
	local montage_arguments timings

	while IFS= read -r frames_directory; do
		directory=$(dirname "$frames_directory")
		prepared=$(mktemp -d -p "$scratch_directory")
		concat_list="$prepared/frames.ffconcat"
		montage_arguments=()

		if [ ! -f "$frames_directory/times.txt" ]; then
			echo "no times.txt in $frames_directory" >&2

			return 1
		fi

		# One row per frame: index, label and how long it shows, the last repeating the gap before it.
		mapfile -t timings < <(LC_ALL=C awk -v fallback="$frame_seconds" '
			{ times[NR] = $2 }
			END {
				for (n = 1; n <= NR; n++) {
					if (n < NR) { gap = times[n + 1] - times[n] } else if (n > 1) { gap = times[n] - times[n - 1] } else { gap = fallback }
					printf "%d\t%02d · %.2fs\t%.4f\n", n - 1, n - 1, times[n], gap
				}
			}' "$frames_directory/times.txt")

		echo "ffconcat version 1.0" >"$concat_list"

		for row in "${timings[@]}"; do
			IFS=$'\t' read -r index label duration <<<"$row"
			frame=$(printf '%s/frame_%03d.png' "$frames_directory" "$index")

			prepared_frame="$prepared/$(basename "$frame")"

			prepare_frame "$frame" "$prepared_frame"

			montage_arguments+=(-label "$label" "$prepared_frame")
			printf "file '%s'\nduration %s\n" "$prepared_frame" "$duration" >>"$concat_list"
		done

		# The concat demuxer drops the last duration unless its file is named once more.
		printf "file '%s'\n" "$prepared_frame" >>"$concat_list"

		ffmpeg -nostdin -loglevel error -y -f concat -safe 0 -i "$concat_list" \
			-vf "split[a][b];[a]palettegen[p];[b][p]paletteuse" -fps_mode vfr -loop 0 "$directory/animation.gif"

		columns=$(awk -v n="${#timings[@]}" 'BEGIN { c = int(sqrt(n)); if (c * c < n) c++; print c }')

		magick montage -background '#202020' -fill white -pointsize 22 "${montage_arguments[@]}" \
			-tile "${columns}x" -geometry '960x>+4+4' "$directory/contact_sheet.png"
	done < <(find "$1" -type d -name frames | sort)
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

	cp -r "$project_directory/.godot" "$comparison_worktree/" 2>/dev/null || true

	import_tree "$comparison_worktree"
}

side_by_side() {
	local before_image after_image relative target

	# Found from inside the directory, so a frames component in --out cannot hide every image.
	while IFS= read -r relative; do
		relative=${relative#./}
		before_image="$output_directory/before/$relative"
		after_image="$output_directory/after/$relative"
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
	done < <(cd "$output_directory/after" && find . -name '*.png' -not -path '*/frames/*' -not -name contact_sheet.png | sort)
}

import_tree "$project_directory"

if [ -z "$comparison_reference" ]; then
	capture_tree "$project_directory" "$output_directory"
	assemble_animations "$output_directory"
	echo "captures written to $output_directory"

	exit 0
fi

rm -rf "$output_directory/before" "$output_directory/after" "$output_directory/compare"

prepare_comparison_worktree
capture_tree "$comparison_worktree" "$output_directory/before"
capture_tree "$project_directory" "$output_directory/after"
assemble_animations "$output_directory/before"
assemble_animations "$output_directory/after"
side_by_side
echo "comparison written to $output_directory/compare"
