#!/usr/bin/env bash
# Fails non-zero when the diff against a base ref adds more than LIMIT lines.
# Generated and mechanical files do not count.
# That covers lock files, Godot .import and .uid files, anything .gitattributes routes to LFS, and binaries.
# The pr-size workflow calls it, and it runs locally as ./.ci/check_pr_size.sh origin/main.

set -euo pipefail

LIMIT=1000
TOP_COUNT=5

base_ref="${1:?usage: check_pr_size.sh <base-ref> [head-ref]}"
head_ref="${2:-HEAD}"

# Attributes come from the base, so a PR cannot hide lines with its own .gitattributes (LFS, -diff, binary).
GIT_ATTR_SOURCE=$(git merge-base "$base_ref" "$head_ref")
export GIT_ATTR_SOURCE

is_excluded_name() {
    case "$1" in
        *.import | *.uid) return 0 ;;
        package-lock.json | */package-lock.json) return 0 ;;
        yarn.lock | */yarn.lock) return 0 ;;
        pnpm-lock.yaml | */pnpm-lock.yaml) return 0 ;;
        *.lock) return 0 ;;
    esac
    return 1
}

is_lfs_path() {
    local attr
    attr=$(git check-attr filter -- "$1")
    [[ "$attr" == *": filter: lfs" ]]
}

total=0
counted=""

# The -z flag keeps odd filenames intact.
# A rename record is "added<TAB>deleted<TAB>" followed by the old path and the new path.
while IFS= read -r -d '' record; do
    added="${record%%$'\t'*}"
    rest="${record#*$'\t'}"
    path="${rest#*$'\t'}"
    if [[ -z "$path" ]]; then
        IFS= read -r -d '' _old_path
        IFS= read -r -d '' path
    fi

    [[ "$added" == "-" ]] && continue
    is_excluded_name "$path" && continue
    is_lfs_path "$path" && continue

    total=$(( total + added ))
    counted+="${added}"$'\t'"${path}"$'\n'
done < <(git diff --numstat -z -M -l0 "${base_ref}...${head_ref}")

if (( total > LIMIT )); then
    printf 'error: this change adds %d lines, over the %d-line limit.\n' "$total" "$LIMIT" >&2
    printf 'Largest files by added lines:\n' >&2
    top=$(printf '%s' "$counted" | sort -t$'\t' -k1,1nr | sed -n "1,${TOP_COUNT}p")
    while IFS=$'\t' read -r count file; do
        printf '  %6d  %s\n' "$count" "$file" >&2
    done <<< "$top"
    printf '\nSplit the change into smaller PRs.\n' >&2
    exit 1
fi

printf 'PR size ok: %d added lines (limit %d).\n' "$total" "$LIMIT"
