#!/usr/bin/env bash
# Fails when the diff adds more than LIMIT lines, and deletions are never capped.
# The total matches the +X on the PR, since every file counts and a binary counts 0.

set -euo pipefail

LIMIT=1000
TOP_COUNT=5

base_reference="${1:?usage: check_pr_size.sh <base-reference> [head-reference]}"
head_reference="${2:-HEAD}"

added_total=0
deleted_total=0
counted=""

# The -z flag keeps odd filenames intact.
# A rename record is "added<TAB>deleted<TAB>" followed by the old path and the new path.
while IFS= read -r -d '' record; do
	added="${record%%$'\t'*}"
	rest="${record#*$'\t'}"
	deleted="${rest%%$'\t'*}"
	path="${rest#*$'\t'}"

	if [[ -z "$path" ]]; then
		IFS= read -r -d '' _old_path
		IFS= read -r -d '' path
	fi

	[[ "$added" == "-" ]] && continue

	added_total=$(( added_total + added ))
	deleted_total=$(( deleted_total + deleted ))
	counted+="${added}"$'\t'"${path}"$'\n'
done < <(git diff --numstat -z -M -l0 "${base_reference}...${head_reference}")

if (( added_total > LIMIT )); then
	printf 'error: this change adds %d lines, over the %d-line limit (%d deleted, not counted).\n' \
		"$added_total" "$LIMIT" "$deleted_total" >&2
	printf 'Largest files by lines added:\n' >&2
	top=$(printf '%s' "$counted" | sort -t$'\t' -k1,1nr | sed -n "1,${TOP_COUNT}p")

	while IFS=$'\t' read -r count file; do
		printf '  %6d  %s\n' "$count" "$file" >&2
	done <<< "$top"
	printf '\nSplit the change into smaller PRs.\n' >&2

	exit 1
fi

printf 'PR size ok: %d lines added (limit %d, %d deleted).\n' "$added_total" "$LIMIT" "$deleted_total"
