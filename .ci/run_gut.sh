#!/usr/bin/env bash
# Runs the gut test suite and prints only the summary highlights on success.
# On failure, prints full output so the breaking test is visible.
# The output gate is check_gut_output.py, the one CI runs too.

set -eu

output=$(./.ci/gut.sh "$@") && status=0 || status=$?

if [ "$status" -ne 0 ]; then
	printf '%s\n' "$output"

	exit "$status"
fi

printf '%s\n' "$output" | python3 .ci/check_gut_output.py
