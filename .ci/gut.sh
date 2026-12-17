#!/usr/bin/env bash
# The one place the GUT suite's command line lives, so every runner tests the same way.
# Extra arguments pass through to GUT, for example -gdir=res://tests/integration -gprefix=test_rallying.

set -eu

# One frame per physics tick, run flat out, so game time is exact and waits cost no wall-clock time.
ticks=$(sed -n 's/^common\/physics_ticks_per_second=//p' project.godot | tr -d '\r')

# An empty --fixed-fps silently means real time, so a missing setting stops the run instead.
case "$ticks" in
	'' | *[!0-9]*)
		echo "physics_ticks_per_second not found in project.godot" >&2

		exit 1
		;;
esac

exec godot --headless --fixed-fps "$ticks" --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit "$@" 2>&1
