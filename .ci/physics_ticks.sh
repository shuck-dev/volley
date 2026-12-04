#!/usr/bin/env bash
# Prints the project's physics tick rate, so tests can run one fixed frame per tick.
# Fails loudly if the setting is missing, since Godot reads an empty --fixed-fps as real time.

set -eu

ticks=$(sed -n 's/^common\/physics_ticks_per_second=//p' project.godot | tr -d '\r')

case "$ticks" in
	'' | *[!0-9]*)
		echo "physics_ticks_per_second not found in project.godot" >&2
		exit 1
		;;
esac

echo "$ticks"
