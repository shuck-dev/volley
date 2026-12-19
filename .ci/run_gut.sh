#!/usr/bin/env bash
# Runs the gut suite, printing only the summary on success and the full output on failure.
# The output gate is check_gut_output.py, the one CI runs too.

set -eu

output=$(./.ci/gut.sh "$@") && status=0 || status=$?

if [ "$status" -ne 0 ]; then
	printf '%s\n' "$output"

	exit "$status"
fi

printf '%s\n' "$output" | python3 .ci/check_gut_output.py
