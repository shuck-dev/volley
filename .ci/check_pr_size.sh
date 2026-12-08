#!/usr/bin/env bash
# Fails non-zero when the diff against a base ref changes more than LIMIT lines, additions plus deletions.
# Every file counts, and a binary file counts 0, so the total matches the +/- GitHub shows on the PR.
# The pr-size workflow calls it, and it runs locally as ./.ci/check_pr_size.sh origin/main.

set -euo pipefail

LIMIT=1000
TOP_COUNT=5

base_ref="${1:?usage: check_pr_size.sh <base-ref> [head-ref]}"
head_ref="${2:-HEAD}"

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
    counted+="$(( added + deleted ))"$'\t'"${path}"$'\n'
done < <(git diff --numstat -z -M -l0 "${base_ref}...${head_ref}")

total=$(( added_total + deleted_total ))

if (( total > LIMIT )); then
    printf 'error: this change is %d lines (+%d -%d), over the %d-line limit.\n' \
        "$total" "$added_total" "$deleted_total" "$LIMIT" >&2
    printf 'Largest files by lines changed:\n' >&2
    top=$(printf '%s' "$counted" | sort -t$'\t' -k1,1nr | sed -n "1,${TOP_COUNT}p")
    while IFS=$'\t' read -r count file; do
        printf '  %6d  %s\n' "$count" "$file" >&2
    done <<< "$top"
    printf '\nSplit the change into smaller PRs.\n' >&2
    exit 1
fi

printf 'PR size ok: %d lines (+%d -%d), limit %d.\n' "$total" "$added_total" "$deleted_total" "$LIMIT"
